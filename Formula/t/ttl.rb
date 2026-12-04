class Ttl < Formula
  desc "Modern traceroute/mtr-style TUI with hop stats and ASN/geo enrichment"
  homepage "https://github.com/lance0/ttl"
  url "https://github.com/lance0/ttl/archive/refs/tags/v0.27.0.tar.gz"
  sha256 "444ff755d8bb7040ced24fe0831fb3a4535d6fd9e60053ad7f56ff4de5cf4eb7"
  license "MIT"

  head "https://github.com/lance0/ttl.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7a1620a6854cefae0d5b957ab05dd097d0f3eb6803685d6c7c125529f69c72e1"
  end

  depends_on "cmake" => :build if OS.ohos?
  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Work around superenv breaking aws-lc-sys `-O0` needed to build CPU Jitter RNG
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?

    system "cargo", "install", *std_cargo_args
    generate_completions_from_executable(bin/"ttl", shell_parameter_format: "--completions=")
  end

  test do
    assert_match "ttl", shell_output("#{bin}/ttl --help")
    assert_match "Insufficient permissions", shell_output("#{bin}/ttl 127.0.0.1 2>&1", 1) unless OS.ohos?

    if OS.ohos?
      # The CI runner has no TTY for the TUI. Give it a PTY and verify that it
      # starts rendering, then terminate it; otherwise the TUI waits forever.
      require "pty"

      pid = nil
      begin
        r, w, pid = PTY.spawn({ "TERM" => "xterm" }, bin/"ttl", "127.0.0.1")
        r.winsize = [24, 80]
        sleep 2

        output = +""
        3.times do
          chunk = r.read_nonblock(16_384, exception: false)
          output << chunk if chunk.is_a?(String)
        end
        assert_match "127.0.0.1", output

        w.write "?"
        sleep 1
        3.times do
          chunk = r.read_nonblock(16_384, exception: false)
          output << chunk if chunk.is_a?(String)
        end
        assert_match "Help", output
      ensure
        if pid
          Process.kill("TERM", pid)
          Process.wait(pid)
        end
        r&.close
        w&.close
      end
    end
  end
end
