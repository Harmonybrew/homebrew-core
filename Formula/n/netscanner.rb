class Netscanner < Formula
  desc "Network scanner with features like WiFi scanning, packetdump and more"
  homepage "https://github.com/Chleba/netscanner"
  url "https://github.com/Chleba/netscanner/archive/refs/tags/v0.6.43.tar.gz"
  sha256 "6f16a5f2359035ec19652aac790eccf93f319b57aefe09693c9aa4f5dcdc1b62"
  license "MIT"
  head "https://github.com/Chleba/netscanner.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "81d2ef6e29532546a4222bdc5278f5094c40dce2a6b57b1b27af6d9f5a96912e"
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
    assert_match version.to_s, shell_output("#{bin}/netscanner --version")

    # Requires elevated privileges for network access
    require "pty"
    require "io/console"

    output = ""
    if OS.ohos? && Process.uid.zero?
      # OHOS test runners may execute as root, where CAP_NET_RAW makes the
      # datalink succeed and the TUI waits forever. Drop to an unprivileged uid
      # for the child so the upstream privilege-failure path is still tested.
      require "rbconfig"

      testpath.chmod(0777)
      home = testpath/"home"
      home.mkpath
      home.chmod(0777)
      old_home = ENV["HOME"]
      ENV["HOME"] = home.to_s
      begin
        runner = "Process::Sys.setgid(65534); Process::Sys.setuid(65534); exec(*ARGV)"
        PTY.spawn(RbConfig.ruby, "-e", runner, "#{bin}/netscanner") do |r, _w, pid|
          r.winsize = [80, 43]
          begin
            r.each_line { |line| output += line }
          rescue Errno::EIO
            # GNU/Linux raises EIO when read is done on closed pty
          end
          Process.wait(pid)
        end
      ensure
        ENV["HOME"] = old_home
      end
    else
      PTY.spawn("#{bin}/netscanner 2>&1") do |r, _w, _pid|
        r.winsize = [80, 43]
        begin
          r.each_line { |line| output += line }
        rescue Errno::EIO
          # GNU/Linux raises EIO when read is done on closed pty
        end
      end
    end
    assert_match "Unable to create datalink channel", output
  end
end
