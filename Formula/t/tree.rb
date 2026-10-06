class Tree < Formula
  desc "Display directories as trees (with optional color/HTML output)"
  homepage "https://oldmanprogrammer.net/source.php?dir=projects/tree"
  url "https://github.com/Old-Man-Programmer/tree/archive/refs/tags/2.3.2.tar.gz"
  sha256 "22cf32e84e3eb508d97a9e991c2c3cc006b9dcf4afed201d96311c5c57d08fcf"
  license "GPL-2.0-or-later"
  revision 1
  compatibility_version 1

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "adc82c6846feb78a313b883c93d42a5eff463ea31e32ff1d09b1b0fe504dfd57"
  end

  deny_network_access!

  def install
    # OpenHarmony is Linux but uses musl libc which lacks the GNU extension
    # strverscmp. The original check (!__linux__ || __ANDROID__) skips the
    # built-in implementation on Linux, assuming glibc. Check __GLIBC__ instead.
    if OS.ohos?
      inreplace "strverscmp.c",
                "#if !defined(__linux__) || defined(__ANDROID__)",
                "#if !defined(__GLIBC__)"
    end
    system "make", "install", "PREFIX=#{prefix}", "MANDIR=#{man}"
  end

  test do
    system bin/"tree", prefix
  end
end
