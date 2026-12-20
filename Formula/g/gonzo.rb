class Gonzo < Formula
  desc "Log analysis TUI"
  homepage "https://gonzo.controltheory.com/"
  url "https://github.com/control-theory/gonzo/archive/refs/tags/v0.5.2.tar.gz"
  sha256 "2e2b83dbfc93a47a0e24e55b99e27f90a95e9bc15b5327a287487b27e6e32e7b"
  license "MIT"
  head "https://github.com/control-theory/gonzo.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "9ce7dce2fc619b4266ea2c52e1e0594551904911e9b83640ac448e1103618d7f"
  end

  depends_on "go" => :build
  depends_on "node" => :build

  deny_network_access!

  if OS.ohos?
    # Vite 8 defaults CSS minification to lightningcss, which has no
    # OpenHarmony native binding; use its WASM build instead.
    patch do
      file "Patches/gonzo/0001-ohos-lightningcss-wasm.patch"
    end
  end

  def fetch
    system "make", "web-deps"
    system "go", "mod", "download"
  end

  def install
    # UI build
    system "make", "web-build"

    ldflags = %W[
      -X main.version=#{version}
      -X main.commit=#{tap.user}
      -X main.buildTime=#{time.iso8601}
      -X main.goVersion=#{Formula["go"].version}
    ]
    system "go", "build", *std_go_args(ldflags:), "./cmd/gonzo"

    generate_completions_from_executable(bin/"gonzo", shell_parameter_format: :cobra)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/gonzo --version")

    (testpath/"app.log").write <<~EOS
      2025-09-01T12:00:00Z INFO app started
      2025-09-01T12:01:00Z ERROR failed to connect to db
      2025-09-01T12:02:00Z WARN retrying connection
    EOS
    output = shell_output("#{bin}/gonzo --test-mode -f #{testpath}/app.log")
    assert_match "Test completed successfully", output
  end
end
