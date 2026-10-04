class Gocheat < Formula
  desc "TUI Cheatsheet for keybindings, hotkeys and more"
  homepage "https://github.com/Achno/gocheat"
  url "https://github.com/Achno/gocheat/archive/refs/tags/v0.1.1.tar.gz"
  sha256 "338e7123411c4a5fb9fe387f7155f1e48d511845fe7f2383718d16abf54b26fc"
  license "MIT"
  head "https://github.com/Achno/gocheat.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5f98c3b5f35455c617f824794ad245a793b412e04bd47d8022fc835e5851ec18"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args
  end

  test do
    output_log = testpath/"output.log"
    pid = if OS.mac?
      spawn bin/"gocheat", [:out, :err] => output_log.to_s
    else
      require "pty"
      PTY.spawn(bin/"gocheat", [:out, :err] => output_log.to_s).last
    end
    sleep 1
    assert_match "Description : keybinding", output_log.read
  ensure
    Process.kill("TERM", pid)
    Process.wait(pid)
  end
end
