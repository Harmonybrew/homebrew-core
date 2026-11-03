class Wstunnel < Formula
  desc "Tunnel all your traffic over Websocket or HTTP2"
  homepage "https://github.com/erebe/wstunnel"
  license "BSD-3-Clause"
  head "https://github.com/erebe/wstunnel.git", branch: "main"

  stable do
    url "https://github.com/erebe/wstunnel/archive/refs/tags/v11.1.0.tar.gz"
    sha256 "3471bfb3c6605deb5f9e1cbdab88cca638c2e31f849c03340b02156ca3ae39e2"

    # Regenerate `Cargo.lock` file
    patch do
      url "https://github.com/erebe/wstunnel/commit/adc9e7dd99a67a817034240626d2ffdbb160397a.patch?full_index=1"
      sha256 "9e8a1554e278e4845e09f25df82b395758096d9f858a394d5280d3f9d529ff39"
      type :backport
    end
  end

  # Upstream creates releases that use a stable tag (e.g., `v1.2.3`) but are
  # labeled as "pre-release" on GitHub before the version is released, so it's
  # necessary to use the `GithubLatest` strategy.
  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "330624e9aff0f7dbcb70c41b5a002e2ff726d5e4ef1ac1b9163ff7eee78891ae"
  end

  depends_on "cmake" => :build if OS.ohos?
  depends_on "rust" => :build

  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Work around superenv breaking aws-lc-sys `-O0` needed to build CPU Jitter RNG
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?

    system "cargo", "install", *std_cargo_args(path: "wstunnel-cli")
  end

  test do
    # OHOS test sessions export NO_COLOR=1, which makes clap interpret the
    # env-backed `--no-color` flag as requiring a value.
    ENV.delete("NO_COLOR") if OS.ohos?
    port = free_port
    pid = spawn bin/"wstunnel", "server", "ws://[::]:#{port}", "--no-color"
    sleep 2

    output = shell_output("curl -sI http://localhost:#{port}")
    assert_match "HTTP/1.1 400 Bad Request", output

    assert_match version.to_s, shell_output("#{bin}/wstunnel --version")
  ensure
    Process.kill("SIGINT", pid)
    Process.wait(pid)
  end
end
