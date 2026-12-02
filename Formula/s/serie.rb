class Serie < Formula
  desc "Rich git commit graph in your terminal"
  homepage "https://lusingander.github.io/serie/"
  url "https://github.com/lusingander/serie/archive/refs/tags/v0.11.1.tar.gz"
  sha256 "70f469e3c4264c88294a94516cadbc7dfe644de4eec76263965904da7d6b4b8e"
  license "MIT"
  head "https://github.com/lusingander/serie.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2404f64f603bdaba2ecff04377e50a03fae49bce6177a075d68cab8e9b57dbbf"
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
