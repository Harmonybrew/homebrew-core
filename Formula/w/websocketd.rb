class Websocketd < Formula
  desc "WebSockets the Unix way"
  homepage "http://websocketd.com"
  url "https://github.com/joewalnes/websocketd/archive/refs/tags/v0.4.1.tar.gz"
  sha256 "6b8fe0fad586d794e002340ee597059b2cfc734ba7579933263aef4743138fe5"
  license "BSD-2-Clause"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d734356c7002aee0f39bd407c4bf33aa24da7a146f04653d3587d6862823658c"
  end

  depends_on "go" => :build

  allow_network_access! :test

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(ldflags: "-X main.version=#{version}")
    man1.install "release/websocketd.man" => "websocketd.1"
  end

  test do
    port = free_port
    pid = spawn bin/"websocketd", "--port=#{port}", "echo", "ok"
    begin
      sleep 2
      assert_equal("404 page not found\n", shell_output("curl -s http://localhost:#{port}"))
    ensure
      Process.kill "TERM", pid
      Process.wait pid
    end
  end
end
