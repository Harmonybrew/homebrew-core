class Serie < Formula
  desc "Rich git commit graph in your terminal"
  homepage "https://lusingander.github.io/serie/"
  url "https://github.com/lusingander/serie/archive/refs/tags/v0.11.3.tar.gz"
  sha256 "4ec71c5f97cc0b40ec93fca9f9ec16d4a19dc9a8bb8211abf27ccbb9fdf5554f"
  license "MIT"
  head "https://github.com/lusingander/serie.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7c90c23b9feb4000f9d4891db1ef9ba2e2c25c56d760d70b0ba77643e9b856d2"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/serie --version")

    system "git", "init"
    system "git", "commit", "--allow-empty", "-m", "Initial commit"

    begin
      output_log = testpath/"output.log"
      if OS.mac?
        pid = spawn bin/"serie", [:out, :err] => output_log.to_s
      else
        require "pty"
        if OS.ohos?
          # The OHOS shell does not forward SIGTERM to its child, so exec serie directly.
          r, _w, pid = PTY.spawn("exec #{bin}/serie > #{output_log}")
        else
          r, _w, pid = PTY.spawn("#{bin}/serie > #{output_log}")
        end
        r.winsize = [80, 130]
      end
      sleep 1
      assert_match "Initial commit", output_log.read
    ensure
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
