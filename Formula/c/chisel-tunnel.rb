class ChiselTunnel < Formula
  desc "Fast TCP/UDP tunnel over HTTP"
  homepage "https://github.com/jpillora/chisel"
  url "https://github.com/jpillora/chisel/archive/refs/tags/v1.12.1.tar.gz"
  sha256 "262f568e1a10ad185b0cf5025cd549b636dd2938cc4d59b24bf89f3269ae7e33"
  license "MIT"
  head "https://github.com/jpillora/chisel.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c557e6dad3a24647a3211ac46e7f0279c587dc3b944bfa66d830716fe22f8646"
  end

  depends_on "go" => :build

  conflicts_with "chisel-ubuntu", because: "both install `chisel` binaries"
  conflicts_with "foundry", because: "both install `chisel` binaries"

  allow_network_access! :test

  def fetch
    system "go", "mod", "download"
  end

  def install
    ldflags = "-X github.com/jpillora/chisel/share.BuildVersion=v#{version}"
    system "go", "build", *std_go_args(ldflags:, output: bin/"chisel")
  end

  test do
    server_port = free_port
    server_pid = spawn bin/"chisel", "server", "-p", server_port.to_s, [:out, :err] => File::NULL

    begin
      sleep 2
      assert_match "Connected", shell_output("curl -v 127.0.0.1:#{server_port} 2>&1")
    ensure
      Process.kill("TERM", server_pid)
      Process.wait(server_pid)
    end
  end
end
