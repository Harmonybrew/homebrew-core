class Jid < Formula
  desc "Json incremental digger"
  homepage "https://github.com/simeji/jid"
  url "https://github.com/simeji/jid/archive/refs/tags/v1.1.3.tar.gz"
  sha256 "5d1092316e13eb3029a76ffd749cf1ad8642511fe3762f00635feea32d24b7d1"
  license "MIT"
  revision 1
  head "https://github.com/simeji/jid.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1b5d6bee1de76e18db0e12e6ca7256c819c32646c692906724abea5b4a461b1f"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    # OHOS: termbox-go uses F_SETOWN fcntl which is not supported on OHOS PTY
    # devices. Patch the cached termbox-go module to use polling instead of
    # SIGIO-driven async I/O.
    if OS.ohos?
      gomodcache = Utils.safe_popen_read("go", "env", "GOMODCACHE").strip
      termbox_dir = Dir.glob("#{gomodcache}/github.com/nsf/termbox-go@*").first
      odie "termbox-go not found in Go module cache" unless termbox_dir
      patch_path = File.expand_path("Patches/jid/0001-termbox-go-fsetown-fix.patch", tap.path)
      system "patch", "-p1", "-d", termbox_dir, "-i", patch_path
    end

    system "go", "build", *std_go_args, "cmd/jid/jid.go"
  end

  test do
    assert_match "jid version v#{version}", shell_output("#{bin}/jid --version")
  end
end
