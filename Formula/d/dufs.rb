class Dufs < Formula
  desc "Static file server"
  homepage "https://github.com/sigoden/dufs"
  url "https://github.com/sigoden/dufs/archive/refs/tags/v0.49.0.tar.gz"
  sha256 "9efc7aeb1ac218141b2a2c08bd13e474c56bc3cef3eddc53644a93b56b6bc6ed"
  license any_of: ["Apache-2.0", "MIT"]

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "57b410c6db3b2da31fa9b89a23badce5dfadf38a8d74e8c576545508343e8ea9"
  end

  depends_on "rust" => :build

  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args

    generate_completions_from_executable(bin/"dufs", shell_parameter_format: "--completions=")
  end

  test do
    port = free_port
    pid = spawn bin/"dufs", bin.to_s, "-b", "127.0.0.1", "--port", port.to_s

    begin
      sleep 2
      read = (bin/"dufs").read
      assert_equal read, shell_output("curl localhost:#{port}/dufs")
    ensure
      Process.kill("SIGINT", pid)
      Process.wait(pid)
    end
  end
end
