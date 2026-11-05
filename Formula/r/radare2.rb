class Radare2 < Formula
  desc "Reverse engineering framework"
  homepage "https://radare.org"
  url "https://github.com/radareorg/radare2/archive/refs/tags/6.2.4.tar.gz"
  sha256 "24f3f7ad24f44defc8fd1460a210f08a40980e0d5555b8e8439da8a92c54dac5"
  license "LGPL-3.0-only"
  revision 1
  head "https://github.com/radareorg/radare2.git", branch: "master"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "20f6ccfe2283ee10f5bfd81c6ff025826d46a508ec563a1da54a6cb7c8cf530b"
  end

  # Required for r2pm (https://github.com/radareorg/radare2-pm/issues/170)
  depends_on "pkgconf"

  if OS.ohos?
    # OHOS uses musl, which does not implement pthread_cancel(); use the
    # pthread_kill() fallback that upstream already uses on Android.
    patch do
      file "Patches/radare2/0001-use-pthread-kill-on-ohos.patch"
    end
  end

  def install
    system "./configure", "--prefix=#{prefix}"
    system "make"
    system "make", "install"
  end

  test do
    assert_match "radare2 #{version}", shell_output("#{bin}/r2 -v")
  end
end
