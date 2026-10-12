class Shell2http < Formula
  desc "Executing shell commands via HTTP server"
  homepage "https://github.com/msoap/shell2http"
  url "https://github.com/msoap/shell2http/archive/refs/tags/v1.18.0.tar.gz"
  sha256 "0182c5d5a4574f7c932172001378132d99ed9b41432d159d70e3a19ef3c29145"
  license "MIT"
  head "https://github.com/msoap/shell2http.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "92f9a3ff2c9ed0ff0052070267e545bbeb98cf478afa6cb5d824546d5c21265d"
  end

  depends_on "go" => :build

  allow_network_access! :test

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(ldflags: "-X main.version=#{version}")

    man1.install "shell2http.1"
  end

  test do
    port = free_port
    pid = spawn bin/"shell2http", "-port", port.to_s, "/echo", "echo brewtest"
    sleep 1
    output = shell_output("curl -s http://localhost:#{port}")
    assert_match "Served by shell2http/#{version}", output

    output = shell_output("curl -s http://localhost:#{port}/echo")
    assert_match "brewtest", output
  ensure
    Process.kill("TERM", pid)
    Process.wait(pid)
  end
end
