class Dufs < Formula
  desc "Static file server"
  homepage "https://github.com/sigoden/dufs"
  url "https://github.com/sigoden/dufs/archive/refs/tags/v0.47.0.tar.gz"
  sha256 "bab9d4fa1654adc6c88523b61bb8697f575334248cf554282e1f87e2329c0569"
  license any_of: ["Apache-2.0", "MIT"]

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "02b41993c9eda22950c92daded549025f00b05fd2ef50557afb66dc38722f068"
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
