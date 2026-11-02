class LcdfTypetools < Formula
  desc "Manipulate OpenType and multiple-master fonts"
  homepage "https://www.lcdf.org/type/"
  url "https://www.lcdf.org/type/lcdf-typetools-2.110.tar.gz"
  sha256 "517f9ee879208679d3224a14d5e6eb20598fc648d5c3562708083d003088a934"
  license "GPL-2.0-or-later"
  head "https://github.com/kohler/lcdf-typetools.git", branch: "master"

  livecheck do
    url :homepage
    regex(/href=.*?lcdf-typetools[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "20c07dedd87444d60817f820df9676bf0d24e80a94757c9e08068ee82cd6c6e5"
  end

  conflicts_with "texlive", because: "both install a `cfftot1` executable"

  def install
    system "./configure", "--disable-dependency-tracking",
                          "--prefix=#{prefix}",
                          "--without-kpathsea"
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
      assert_includes shell_output("#{bin}/otfinfo -p '#{font}'"), "Lato"
    else
      if OS.mac?
        font_name = "Arial Unicode"
        font_dir = "/Library/Fonts"
      else
        font_name = "DejaVuSans"
        font_dir = "/usr/share/fonts/truetype/dejavu"
      end
      assert_includes shell_output("#{bin}/otfinfo -p '#{font_dir}/#{font_name}.ttf'"), font_name.delete(" ")
    end
  end
end
