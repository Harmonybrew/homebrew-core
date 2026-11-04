class VorbisTools < Formula
  desc "Ogg Vorbis CODEC tools"
  homepage "https://github.com/xiph/vorbis-tools"
  url "https://ftp.osuosl.org/pub/xiph/releases/vorbis/vorbis-tools-1.4.3.tar.gz"
  mirror "https://mirror.csclub.uwaterloo.ca/xiph/releases/vorbis/vorbis-tools-1.4.3.tar.gz"
  sha256 "a1fe3ddc6777bdcebf6b797e7edfe0437954b24756ffcc8c6b816b63e0460dde"
  license all_of: [
    "LGPL-2.0-or-later", # intl/ (libintl)
    "GPL-2.0-or-later", # share/
    "GPL-2.0-only", # oggenc/, vorbiscomment/
  ]

  livecheck do
    url "https://ftp.osuosl.org/pub/xiph/releases/vorbis/?C=M&O=D"
    regex(%r{href=(?:["']?|.*?/)vorbis-tools[._-]v?(\d+(?:\.\d+)+)\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "900960eca087290c48ac8095044cbd962012822fcef747a952bae07a2de7608f"
  end

  depends_on "pkgconf" => :build
  depends_on "flac"
  depends_on "libao"
  depends_on "libogg"
  depends_on "libvorbis"

  uses_from_macos "curl"

  on_monterey :or_newer do
    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build
  end

  if OS.ohos?
    # OHOS libc does not export the pthread cancellation API, but ogg123 calls
    # pthread_testcancel(). ogg123 never cancels its worker thread, so replace
    # the cancellation point with a no-op.
    patch do
      file "Patches/vorbis-tools/0001-ohos-pthread-cancel.patch"
    end
  end

  def install
    # vorbis-tools uses K&R function definitions, which C23 no longer supports
    # getopt.c:211:11: error: unknown type name 'str'
    ENV.append "CFLAGS", "-std=gnu17"

    if OS.mac? && (MacOS.version >= :monterey)
      # Workaround for Xcode 14 ld.
      system "autoreconf", "--force", "--install", "--verbose"
    end

    # Fix compile with newer Clang
    ENV.append_to_cflags "-Wno-implicit-function-declaration" if DevelopmentTools.clang_build_version >= 1403

    system "./configure", *std_configure_args, "--disable-nls", "--without-speex"
    system "make", "install"
  end

  test do
    system bin/"oggenc", test_fixtures("test.wav"), "-o", "test.ogg"
    assert_path_exists testpath/"test.ogg"
    output = shell_output("#{bin}/ogginfo test.ogg")
    assert_match "20.625000 kb/s", output
  end
end
