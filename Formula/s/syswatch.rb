class Syswatch < Formula
  desc "Cross-platform system diagnostics TUI"
  homepage "https://www.netwatchlabs.com/labs/syswatch"
  url "https://github.com/matthart1983/syswatch/archive/refs/tags/v0.15.0.tar.gz"
  sha256 "88ba754dcb27c40ef1965abebbda448da8cb83306f1a90b6e28cad96d54292e1"
  license "MIT"
  head "https://github.com/matthart1983/syswatch.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a13a9d3998911d72973d7ca62c93cc216a16d0670d972f093830973308a5d486"
  end

  depends_on "rust" => :build

  on_macos do
    depends_on arch: :arm64 # test fails on Intel macOS
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    require "pty"
    require "io/console"

    ENV["TERM"] = "xterm"
    output_log = testpath/"output.log"
    PTY.spawn(bin/"syswatch", [:out, :err] => output_log.to_s) do |r, w, pid|
      r.winsize = [80, 130]
      sleep 2
      # bring up help dialog
      w.write "?"
      sleep 2
    ensure
      Process.kill("TERM", pid)
    end

    output = output_log.read.scrub
    assert_match "Services", output
    # match text in help dialog
    assert_match "Procs tab", output
  end
end
