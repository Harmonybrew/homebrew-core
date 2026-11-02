class FzfMake < Formula
  desc "Fuzzy finder with preview window for various command runners including make"
  homepage "https://github.com/kyu08/fzf-make"
  url "https://github.com/kyu08/fzf-make/archive/refs/tags/v0.76.0.tar.gz"
  sha256 "9183f49fe2026477288630a06b50a899a00d5a2786d45e2d4860e9f3e3ac79d4"
  license "MIT"
  head "https://github.com/kyu08/fzf-make.git", branch: "main"

  no_autobump! because: :bumped_by_upstream

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "592d0b799ef686e9ff4d5ee564cc76361647a1b8c920527b724c8a53492d0d14"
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
    assert_match version.to_s, shell_output("#{bin}/fzf-make -v")

    (testpath/"Makefile").write <<~MAKE
      brew:
        cc test.c -o test
    MAKE

    begin
      output_log = testpath/"output.log"
      if OS.mac?
        pid = spawn bin/"fzf-make", [:out, :err] => output_log.to_s
      else
        require "pty"
        r, _w, pid = PTY.spawn("#{bin}/fzf-make > #{output_log} 2>&1")
        r.winsize = [80, 130]
      end
      sleep 5
      assert_match "make brew", output_log.read
    ensure
      if OS.ohos?
        # On OHOS the shell started by PTY.spawn does not exec fzf-make, so
        # signalling only the shell PID leaves the child running. Signal the
        # whole PTY process group instead.
        Process.kill("TERM", -pid)
      else
        Process.kill("TERM", pid)
      end
      Process.wait(pid)
    end
  end
end
