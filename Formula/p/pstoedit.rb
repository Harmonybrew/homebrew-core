class Pstoedit < Formula
  desc "Convert PostScript and PDF files to editable vector graphics"
  homepage "http://www.pstoedit.net/"
  url "https://github.com/woglu/pstoedit/archive/refs/tags/v4.4.tar.gz"
  sha256 "da1ba1f1ef9c96f2b8845fafb430f0492314eafb7570976f4c5b44a97bb20fd3"
  license "GPL-2.0-or-later"
  compatibility_version 1

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "98c6f990d18560c590e0555d5f523ff8eb3ac50d41a47739d661622dc0c2a73c"
  end

  depends_on "autoconf" => :build
  depends_on "autoconf-archive" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build
  depends_on "pkgconf" => :build

  depends_on "gd"
  depends_on "ghostscript"
  depends_on "imagemagick"
  depends_on "libzip"
  depends_on "plotutils"

  deny_network_access!

  def install
    # Workaround for windows only header `io.h`
    inreplace "src/drvsvg.cpp", "#include <io.h>", "#include <unistd.h>\n#include <fcntl.h>"

    system "autoreconf", "--force", "--install", "--verbose"
    if OS.ohos?
      # OHOS has no libstdc++; force configure's -lstdc++ probe to fail so clang
      # links its default C++ runtime.
      system "./configure", "--enable-docs=no", "ac_cv_lib_stdcpp_main=no", *std_configure_args
    else
      system "./configure", "--enable-docs=no", *std_configure_args
    end

    # The GitHub release tarball does not ship the generated manpage (pstoedit.1),
    # so building the doc/ subdir fails. Build/install only src/ and config/.
    system "make", "-C", "src", "install"
    system "make", "-C", "config", "install"
  end

  test do
    system bin/"pstoedit", "-f", "gs:pdfwrite", test_fixtures("test.ps"), "test.pdf"
    assert_path_exists testpath/"test.pdf"
  end
end
