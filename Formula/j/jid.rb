class Jid < Formula
  desc "Json incremental digger"
  homepage "https://github.com/simeji/jid"
  url "https://github.com/simeji/jid/archive/refs/tags/v1.1.3.tar.gz"
  sha256 "5d1092316e13eb3029a76ffd749cf1ad8642511fe3762f00635feea32d24b7d1"
  license "MIT"
  revision 2
  head "https://github.com/simeji/jid.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "740f01849423184e558128b0518913c31f6995884a02f23b260ed2d30625cfb0"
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
      patch_path = File.expand_path("Patches/jid/0001-termbox-go-fsetown-fix.patch", tap.path)
      system "patch", "-p1", "-d", termbox_dir, "-i", patch_path
    end

    system "go", "build", *std_go_args, "cmd/jid/jid.go"
  end

  test do
    assert_match "jid version v#{version}", shell_output("#{bin}/jid --version")
  end
end
