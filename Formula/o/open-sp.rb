class OpenSp < Formula
  desc "SGML parser"
  homepage "https://openjade.sourceforge.net/"
  url "https://downloads.sourceforge.net/project/openjade/opensp/1.5.2/OpenSP-1.5.2.tar.gz"
  sha256 "57f4898498a368918b0d49c826aa434bb5b703d2c3b169beb348016ab25617ce"
  license "X11"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "21535fdfb21bbb70a02f8cef8f2dc95dc0fe104d10f6c07583b0351d44cf36a6"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "docbook" => :build
  depends_on "ghostscript" => :build
  depends_on "libtool" => :build
  depends_on "xmlto" => :build

  on_macos do
    depends_on "gettext"
  end

  # Apply Gentoo patch to fix build error: ISO C++11 does not allow access declarations
  patch do
    url "https://gitweb.gentoo.org/repo/gentoo.git/plain/app-text/opensp/files/opensp-1.5.2-c11-using.patch?id=688d9675782dfc162d4e6cff04c668f7516118d0"
    sha256 "3ebd2526e0f41a12b9107a09ece834043678d499252c28941eeb2a5676b1ce5e"
    type :unofficial
  end

  def install
    ENV["XML_CATALOG_FILES"] = "#{etc}/xml/catalog"

    # The included ./configure file is too old to work with Xcode 12
    system "autoreconf", "--force", "--install", "--verbose"
    if OS.ohos?
      # OHOS does not provide the getopt(1) command required by xmlto, so skip docs.
      system "./configure", "--mandir=#{man}",
                            "--enable-http",
                            "--enable-default-catalog=#{etc}/sgml/catalog",
                            "--disable-doc-build",
                            *std_configure_args
    else
      system "./configure", "--mandir=#{man}",
                            "--enable-http",
                            "--enable-default-catalog=#{etc}/sgml/catalog",
                            *std_configure_args
    end
    system "make", "pkgdatadir=#{share}/sgml/opensp", "install"
  end

  test do
    (testpath/"eg.sgml").write <<~SGML
      <!DOCTYPE TESTDOC [

      <!ELEMENT TESTDOC - - (TESTELEMENT)+>
      <!ELEMENT TESTELEMENT - - (#PCDATA)>

      ]>
      <TESTDOC>
        <TESTELEMENT>Hello</TESTELEMENT>
      </TESTDOC>
    SGML

    system bin/"onsgmls", "--warning=type-valid", "eg.sgml"
  end
end
