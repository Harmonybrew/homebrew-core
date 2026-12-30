class Azurite < Formula
  desc "Lightweight server clone of Azure Storage that simulates it locally"
  homepage "https://github.com/Azure/Azurite"
  url "https://registry.npmjs.org/azurite/-/azurite-3.38.0.tgz"
  sha256 "2b5549bd7a53fa8550b6e9000a7cd60f9b7172efb490fce516560e446eabc181"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ae18d0100b9363c3e6987fbe4ec3302869c73f9364a0a325ebf83290561b3e55"
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/azurite --version")

    blob_port = free_port.to_s
    queue_port = free_port.to_s
    table_port = free_port.to_s

    pid = spawn bin/"azurite", "--location", testpath/"data",
                               "--debug", testpath/"log.txt",
                               "--blobPort", blob_port,
                               "--queuePort", queue_port,
                               "--tablePort", table_port

    if OS.ohos?
      # Azurite can take several seconds to start up and create its debug log,
      # so poll for the log file instead of relying on a fixed sleep.
      # Azurite startup is slower in the OHOS test environment, so poll instead of upstream's fixed sleep 2.
      deadline = Time.now + 30
      sleep 2 until Time.now > deadline || (testpath/"log.txt").exist?
    else
      sleep 2
    end

    assert_match "Azurite Blob service is starting", (testpath/"log.txt").read
    assert_path_exists testpath/"log.txt"

    assert_match "InvalidQueryParameterValue", shell_output("curl --silent http://127.0.0.1:#{blob_port} 2>&1")
    shell_output("curl --silent http://127.0.0.1:#{queue_port} 2>&1")
    shell_output("curl --silent http://127.0.0.1:#{table_port} 2>&1")
  ensure
    Process.kill("TERM", pid) if pid
    Process.wait(pid)
  end
end
