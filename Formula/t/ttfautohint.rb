class Ttfautohint < Formula
  desc "Auto-hinter for TrueType fonts"
  homepage "https://www.freetype.org/ttfautohint/"
  url "https://downloads.sourceforge.net/project/freetype/ttfautohint/1.8.4/ttfautohint-1.8.4.tar.gz"
  sha256 "8a876117fa6ebfd2ffe1b3682a9a98c802c0f47189f57d3db4b99774206832e1"
  license any_of: ["FTL", "GPL-2.0-or-later"]

  livecheck do
    url "https://sourceforge.net/projects/freetype/rss?path=/ttfautohint"
    regex(%r{url=.*?/ttfautohint[._-]v?(\d+(?:\.\d+)+)\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d015f621d8ad95dc70482797e0d90844f2514eebbb6e287f628c280bd7b4ac97"
  end

  head do
    url "https://repo.or.cz/ttfautohint.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "bison" => :build
    depends_on "libtool" => :build
  end

  depends_on "pkgconf" => :build
  depends_on "freetype"
  depends_on "harfbuzz"
  depends_on "libpng"

  def install
    system "./bootstrap" if build.head?
    system "./configure", "--disable-silent-rules",
                          "--without-doc",
                          "--without-qt",
                          *std_configure_args
    system "make", "install"
  end

  test do
    if OS.ohos?
      # OpenHarmony does not ship the DejaVu fonts assumed by the generic Linux
      # test. Homebrew's portable Ruby bundles a real TrueType font for its RDoc
      # templates, so use that instead of relying on a system font package.
      font = Dir[File.join(HOMEBREW_LIBRARY_PATH, "vendor/portable-ruby/*",
                           "lib/ruby/gems/*/gems/rdoc-*/lib/rdoc/generator/template",
                           "darkfish/fonts/Lato-Regular.ttf")].first
      assert font && File.exist?(font), "no bundled TrueType font found for the OHOS test"
      cp font, testpath
      system bin/"ttfautohint", File.basename(font), "output.ttf"
    else
      if OS.mac?
        font_name = "Arial Unicode.ttf"
        font_dir = "/Library/Fonts"
      else
        font_name = "DejaVuSans.ttf"
        font_dir = "/usr/share/fonts/truetype/dejavu"
      end
      cp "#{font_dir}/#{font_name}", testpath
      system bin/"ttfautohint", font_name, "output.ttf"
    end
    assert_path_exists testpath/"output.ttf"
  end
end
