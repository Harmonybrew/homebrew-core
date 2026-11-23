class Autobrr < Formula
  desc "Modern, easy to use download automation for torrents and usenet"
  homepage "https://autobrr.com/"
  url "https://github.com/autobrr/autobrr/archive/refs/tags/v1.91.1.tar.gz"
  sha256 "336a300b521ec59869047680032d0af5f3c42d56264fa82a3670e1bf3cb3c3d3"
  license "GPL-2.0-or-later"
  head "https://github.com/autobrr/autobrr.git", branch: "develop"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "dd33c29855c5956463444ea29a9519f45519f0f3e991fa28faf870fa7270580c"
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
    url "https://github.com/tailwindlabs/tailwindcss/archive/refs/tags/v4.3.3.tar.gz"
    sha256 "e702ce2493505287e8f6cab2dd1e0c14f154e57c296854d4ded38bde5da2be6e"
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
      oxide_dir = Dir["web/node_modules/.pnpm/@tailwindcss+oxide@4.3.3*/node_modules/@tailwindcss/oxide"].first
      odie "Tailwind oxide package not found" if oxide_dir.nil?
      resource("tailwindcss").stage do
        system "cargo", "build", "--lib", "--release", "--locked",
               "--target", "aarch64-unknown-linux-ohos",
               "--manifest-path", "crates/node/Cargo.toml"
        cp "target/aarch64-unknown-linux-ohos/release/libtailwind_oxide.so",
           buildpath/oxide_dir/"tailwindcss-oxide.openharmony-arm64.node"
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
