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
  compatibility_version 1

  livecheck do
    url "https://sourceware.org/elfutils/ftp/"
    regex(%r{href=(?:["']?v?(\d+(?:\.\d+)+)/?["' >]|.*?elfutils[._-]v?(\d+(?:\.\d+)+)\.t)}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b0aeb733b115dc64d80e011deb4b89af535ccaf3682bef50ca1704fc5e846f5a"
  end

  depends_on "m4" => :build
  depends_on "pkgconf" => :build
  depends_on "bzip2"
  depends_on :linux
  depends_on "xz"
  depends_on "zlib-ng-compat"
  depends_on "zstd"

  if OS.ohos?
    # musl provides neither argp nor libintl, and argp-standalone needs the
    # latter for its gettext calls.
    depends_on "argp-standalone"
    depends_on "gettext"
  end

  if OS.ohos?
    # OHOS's musl libc lacks fts(3), GNU obstack and glibc extensions such
    # as program_invocation_short_name.  The patch adds minimal fts(3) and
    # obstack implementations to libeu, next to its other sources; no
    # upstream file is renamed or moved.
    patch do
      file "Patches/elfutils/0001-ohos-musl-compat.patch"
    end
  end

  deny_network_access!

  def install
    if OS.ohos?
      # The compatibility sources above provide fts and obstack from libeu,
      # which configure's AC_SEARCH_LIBS probes cannot see before the build.
      ENV["ac_cv_search_argp_parse"] = "-largp -lintl"
      ENV["ac_cv_search_fts_close"] = "none required"
      ENV["ac_cv_search__obstack_free"] = "none required"
      ENV["ac_cv_bad_fts"] = "no"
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
    system "./configure", *args, *std_configure_args
    if OS.ohos?
      # gettext is not part of OHOS's libc, so programs using _() need libintl
      # at link time.  Shared libraries get it via $(LIBINTL) from the patch.
      # It is passed at make time because configure's test programs would not
      # find libintl at run time if every link pulled it in.
      system "make", "LIBS=-lintl"
      system "make", "install", "LIBS=-lintl"
    else
      system "make"
      system "make", "install"
    end
  end

  test do
    assert_match "elf_kind", shell_output("#{bin}/eu-nm #{bin}/eu-nm")
  end
end
