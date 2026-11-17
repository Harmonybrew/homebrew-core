class MonoLibgdiplus < Formula
  desc "GDI+-compatible API on non-Windows operating systems"
  homepage "https://www.mono-project.com/docs/gui/libgdiplus/"
  url "https://dl.winehq.org/mono/sources/libgdiplus/libgdiplus-6.2.tar.gz"
  sha256 "683adb7d99d03f6ee7985173a206a2243f76632682334ced4cae2fcd20c83bc9"
  license "MIT"

  livecheck do
    url "https://gitlab.winehq.org/api/v4/projects/1906/releases"
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :json do |json, regex|
      json.map { |item| item["tag_name"]&.[](regex, 1) }
    end
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "04819ebb214ab214f652cae4770fcda5f265b179a29825683237a0354238e94d"
  end

  depends_on "pkgconf" => :build

  depends_on "cairo"
  depends_on "fontconfig"
  depends_on "giflib"
  depends_on "glib"
  depends_on "harfbuzz"
  depends_on "jpeg-turbo"
  depends_on "libexif"
  depends_on "libpng"
  depends_on "libtiff"
  depends_on "pango"

  on_macos do
    depends_on "freetype"
    depends_on "gettext"
  end

  def install
    if OS.ohos?
      # libgdiplus calls pango_fc_font_map_set_config() from pangoft2, but its
      # configure only adds pangocairo's public libraries. ld.lld resolves
      # symbols only from libraries on the link line, so add pangoft2 explicitly.
      ENV.append "LIBS", "-lpangoft2-1.0"
    end

    system "./configure", "--disable-silent-rules",
                          "--without-x11",
                          *std_configure_args
    system "make"
    system "./tests/testbits"
    system "make", "install"
  end

  test do
    # Since no headers are installed, we just test that we can link with
    # libgdiplus
    (testpath/"test.c").write <<~C
      int main() {
        return 0;
      }
    C
    system ENV.cc, "test.c", "-L#{lib}", "-lgdiplus", "-o", "test"
  end
end
