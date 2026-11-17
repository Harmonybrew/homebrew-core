require File.expand_path("../../Abstract/portable-formula", __dir__)

class PortableLibiconv < PortableFormula
  desc "Conversion library"
  homepage "https://www.gnu.org/software/libiconv/"
  url "https://ftpmirror.gnu.org/gnu/libiconv/libiconv-1.19.1.tar.gz"
  mirror "https://ftp.gnu.org/gnu/libiconv/libiconv-1.19.1.tar.gz"
  sha256 "9a06844846d664d7122161700c10a64480d7c7bcead3091925a785b38c91edab"
  license all_of: ["GPL-3.0-or-later", "LGPL-2.0-or-later"]

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "61dddc66949662a86ebca87f9276aa5c8f63b486497b591566295473afc72ad7"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "gperf" => :build

  def install
    ENV.deparallelize

    # Reported at https://savannah.gnu.org/bugs/index.php?66170
    ENV.append_to_cflags "-Wno-incompatible-function-pointer-types" if DevelopmentTools.clang_build_version >= 1500 || OS.ohos?

    args = %W[
      --enable-extra-encodings
      --enable-static
      --docdir=#{doc}
      --disable-shared
    ]
    system "./configure", *args, *std_configure_args unless OS.ohos?

    make_args = %W[
      CFLAGS=#{ENV.cflags}
      CC=#{ENV.cc}
      ACLOCAL=aclocal
      AUTOMAKE=automake
    ]

    # Makefile.devel may regenerate configure and Makefile.in when the release
    # tarball's generated files are older than their sources. Bootstrap the
    # build system before configuring so config.status includes every automake
    # substitution, such as AM_JOBSERVER.
    system "make", "-f", "Makefile.devel", *make_args
    system "./configure", *args, *std_configure_args if OS.ohos?

    system "make", "install"
  end

  test do
    system bin/"iconv", "--help"
  end
end
