class Elfutils < Formula
  desc "Libraries and utilities for handling ELF objects"
  homepage "https://fedorahosted.org/elfutils/"
  # The ftp/ path returns 403 for this release, so use the published copy.
  url "https://sourceware.org/pub/elfutils/0.197/elfutils-0.197.tar.bz2"
  sha256 "1fdf525f22dcf796d99a99ba3ea00a1f7b1ae5421bc62e8443a708920b99b904"
  license all_of: [
    "GPL-3.0-or-later", # programs
    { any_of: ["GPL-2.0-or-later", "LGPL-3.0-or-later"] }, # libraries
    "GFDL-1.3-no-invariants-or-later", # eu-readelf.1
  ]
  revision 2
  compatibility_version 1

  livecheck do
    url "https://sourceware.org/elfutils/ftp/"
    regex(%r{href=(?:["']?v?(\d+(?:\.\d+)+)/?["' >]|.*?elfutils[._-]v?(\d+(?:\.\d+)+)\.t)}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e3a069b19562b17e9f43a9979e4506ad719ed4d7234070883fc5a90548eb568c"
  end

  depends_on "m4" => :build
  depends_on "pkgconf" => :build
  depends_on "bzip2"
  depends_on :linux
  depends_on "xz"
  depends_on "zlib-ng-compat"
  depends_on "zstd"

  if OS.ohos?
    # muslext provides fts and obstack; argp comes from argp-standalone and
    # gettext provides libintl.
    depends_on "argp-standalone"
    depends_on "gettext"
    depends_on "muslext"
  end

  deny_network_access!

  def install
    if OS.ohos?
      ENV.append "CFLAGS", "-include ctype.h -include muslext/gnu.h -include muslext/program.h"
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -largp -lintl -lmuslext"
      ENV.append "LIBS", "-largp -lintl -lmuslext"
    end

    args = %w[
      --disable-silent-rules
      --disable-libdebuginfod
      --disable-debuginfod
      --with-bzlib
      --with-lzma
      --with-zlib
      --with-zstd
    ]
    args << "--with-libintl-prefix=#{formula_opt_prefix("gettext")}" if OS.ohos?
    system "./configure", *args, *std_configure_args
    if OS.ohos?
      system "make", "LIBS=-lintl -lmuslext", "LIBINTL=-lintl"
      system "make", "install", "LIBS=-lintl -lmuslext", "LIBINTL=-lintl"
    else
      system "make"
      system "make", "install"
    end
  end

  test do
    assert_match "elf_kind", shell_output("#{bin}/eu-nm #{bin}/eu-nm")
  end
end
