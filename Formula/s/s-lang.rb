class SLang < Formula
  desc "Library for creating multi-platform software"
  homepage "https://www.jedsoft.org/slang/"
  url "https://www.jedsoft.org/releases/slang/slang-2.3.3.tar.bz2"
  sha256 "f9145054ae131973c61208ea82486d5dd10e3c5cdad23b7c4a0617743c8f5a18"
  license "GPL-2.0-or-later"

  livecheck do
    url "https://www.jedsoft.org/releases/slang/"
    regex(/href=.*?slang[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d8d7ef823262d21f36c1d86a2915136f45bcdd93450b7bfd1ca9609032bab2c1"
  end

  depends_on "libpng"
  # OHOS has no system terminfo database and ncurses is keg-only here;
  # link Homebrew's ncurses instead of falling back to libtermcap.
  depends_on "ncurses" if OS.ohos?

  def install
    png = Formula["libpng"]
    if OS.ohos?
      # OHOS has no system terminfo database, so point configure at the
      # Homebrew ncurses installation to avoid the legacy -ltermcap fallback.
      ncurses = Formula["ncurses"]
      ENV["ac_cv_path_nc5config"] = (formula_opt_bin("ncurses")/"ncursesw#{ncurses.version.major}-config").to_s
    end
    system "./configure", "--prefix=#{prefix}",
                          "--with-pnglib=#{png.lib}",
                          "--with-pnginc=#{png.include}",
                          "--without-pcre" # avoid EOL `pcre`
    ENV.deparallelize
    system "make"
    system "make", "install"
  end

  test do
    assert_equal "Hello World!", shell_output("#{bin}/slsh -e 'message(\"Hello World!\");'").strip
  end
end
