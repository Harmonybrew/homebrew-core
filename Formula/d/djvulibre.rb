class Djvulibre < Formula
  desc "DjVu viewer"
  homepage "https://djvu.sourceforge.net/"
  url "https://downloads.sourceforge.net/project/djvu/DjVuLibre/3.5.30/djvulibre-3.5.30.tar.gz"
  sha256 "ee5e457d4cfebe566f94b99e5e3d3cc7f5c79ddb741c2ac2ba2e456f00329644"
  license "GPL-2.0-or-later"
  compatibility_version 1

  livecheck do
    url :stable
    regex(%r{url=.*?/djvulibre[._-]v?(\d+(?:\.\d+)+)\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3ba00c326c859df43d5df44afaabfb8b64377cc76fbbc73fc79297f54c92d393"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build
  depends_on "jpeg-turbo"
  depends_on "libtiff"

  deny_network_access!

  if OS.ohos?
    # OpenHarmony's musl libc declares the PTHREAD_CANCEL_* constants but does
    # not provide the pthread cancellation functions (pthread_cancel,
    # pthread_setcancelstate, pthread_setcanceltype), so the calls must be
    # compiled out as is already done for Android.
    patch do
      file "Patches/djvulibre/0001-ohos-do-not-use-pthread-cancellation.patch"
    end
  end

  def install
    system "./autogen.sh"
    # Don't build X11 GUI apps, Spotlight Importer or Quick Look plugins
    system "./configure", "--prefix=#{prefix}", "--disable-desktopfiles"
    system "make"
    system "make", "install"
    (share/"doc/djvu").install Dir["doc/*"]
  end

  test do
    output = shell_output("#{bin}/djvused -e n #{share}/doc/djvu/lizard2002.djvu")
    assert_equal "2", output.strip
  end
end
