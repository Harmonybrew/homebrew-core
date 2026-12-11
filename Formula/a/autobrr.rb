class Autobrr < Formula
  desc "Modern, easy to use download automation for torrents and usenet"
  homepage "https://autobrr.com/"
  url "https://github.com/autobrr/autobrr/archive/refs/tags/v1.92.0.tar.gz"
  sha256 "79b7e53b064e619c60a7cf40a1d99a92a711378f1f53321a06909127902d8f02"
  license "GPL-2.0-or-later"
  head "https://github.com/autobrr/autobrr.git", branch: "develop"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "9eec2bc70ab1d7b584f84cec13cc523a77af308a31f4e89eae9c85c50af9213c"
  end

  depends_on "go" => :build
  depends_on "node" => :build
  depends_on "pnpm" => :build
  depends_on "rust" => :build if OS.ohos?

  if OS.ohos?
    # OpenHarmony has no native lightningcss binding, so use its WASM
    # fallback. Tailwind oxide is built from source below.
    patch do
      file "Patches/autobrr/0001-ohos-web-wasm-bindings.patch"
    end
  end

  resource "tailwindcss" do
    url "https://github.com/tailwindlabs/tailwindcss/archive/refs/tags/v4.3.5.tar.gz"
    sha256 "8bc2c1b297de1feb8910709f1a95369440d6689c26ad2cca8083e2acfbf69d36"
  end

  allow_network_access! :test

  def fetch
    system "pnpm", "with", "current", "--dir", "web", "fetch"
    system "go", "mod", "download"
    if OS.ohos?
      resource("tailwindcss").stage do
        system "cargo", "fetch", "--locked"
      end
    end
  end

  def install
    system "pnpm", "--offline", "with", "current", "--dir", "web", "install", "--frozen-lockfile"

    if OS.ohos?
      oxide = buildpath.glob("web/node_modules/.pnpm/@tailwindcss+oxide@*/node_modules/@tailwindcss/oxide").first
      odie "Tailwind oxide package not found" if oxide.nil?
      oxide_version = (oxide/"package.json").read[/"version":\s*"([^"]+)"/, 1]
      resource_version = resource("tailwindcss").version.to_s
      if oxide_version != resource_version
        odie "@tailwindcss/oxide #{oxide_version} does not match tailwindcss resource #{resource_version}"
      end
      resource("tailwindcss").stage do
        system "cargo", "build", "--lib", "--release", "--locked",
               "--target", "aarch64-unknown-linux-ohos",
               "--manifest-path", "crates/node/Cargo.toml"
        cp "target/aarch64-unknown-linux-ohos/release/libtailwind_oxide.so",
           oxide/"tailwindcss-oxide.openharmony-arm64.node"
      end
    end

    system "pnpm", "with", "current", "--dir", "web", "run", "build"

    system "go", "build", *std_go_args(output: bin/"autobrr", ldflags: :goreleaser), "./cmd/autobrr"
    system "go", "build", *std_go_args(output: bin/"autobrrctl", ldflags: :goreleaser), "./cmd/autobrrctl"

    (var/"autobrr").mkpath
  end

  service do
    run [opt_bin/"autobrr", "--config", var/"autobrr/"]
    keep_alive true
    log_path var/"log/autobrr.log"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/autobrrctl version")

    port = free_port

    (testpath/"config.toml").write <<~TOML
      host = "127.0.0.1"
      port = #{port}
      logLevel = "INFO"
      checkForUpdates = false
      sessionSecret = "secret-session-key"
    TOML

    pid = spawn bin/"autobrr", "--config", testpath/""
    begin
      sleep 4
      system "curl", "-s", "--fail", "http://127.0.0.1:#{port}/api/healthz/liveness"
    ensure
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
