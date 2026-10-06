class Xmlto < Formula
  desc "Convert XML to another format (based on XSL or other tools)"
  homepage "https://codeberg.org/xmlto/xmlto"
  url "http://ftp.debian.org/debian/pool/main/x/xmlto/xmlto_0.0.29.orig.tar.bz2"
  sha256 "6000d8e8f0f9040426c4f85d7ad86789bc88d4aeaef585c4d4110adb0b214f21"
  license "GPL-2.0-or-later"
  revision 2

  livecheck do
    url "https://codeberg.org/xmlto/xmlto.git"
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "66aaf4696003fffa8f28b33fdac44487145ec226cab0a0ee2f1dc4a1e128f650"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  # OpenHarmony: upstream now only declares gnu-getopt inside `on_macos`, but keep it
  # here so the OHOS build dependency set stays unchanged.
  depends_on "gnu-getopt" => :build if OS.ohos?

  depends_on "docbook"
  depends_on "docbook-xsl"
  # OpenHarmony: xmlto's script needs bash, which OHOS users do not have at /usr/bin/bash.
  depends_on "bash" if OS.ohos?

  uses_from_macos "libxslt"

  on_macos do
    # Doesn't strictly depend on GNU getopt, but macOS system getopt(1)
    # does not support longopts in the optstring, so use GNU getopt.
    depends_on "gnu-getopt"
  end

  def install
    # GNU getopt is keg-only, so point configure to it
    ENV["GETOPT"] = formula_opt_bin("gnu-getopt")/"getopt" if OS.mac?
    # Find our docbook catalog
    ENV["XML_CATALOG_FILES"] = "#{etc}/xml/catalog"

    ENV.deparallelize
    system "autoreconf", "--force", "--install", "--verbose"
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
    # Fix shebang and BASH variable: ensure brew bash is used regardless of what configure detected.
    # OpenHarmony: configure hard-codes /usr/bin/bash, which OHOS users do not have, so this
    # must only run on OHOS.
    if OS.ohos?
      inreplace bin/"xmlto" do |s|
        s.gsub!(/^#!.*\/bash/, "#!#{Formula["bash"].opt_bin}/bash")
        s.gsub!(/^BASH=.*\/bash/, "BASH=#{Formula["bash"].opt_bin}/bash")
      end
    end
  end

  test do
    (testpath/"test").write <<~EOS
      <?xmlif if foo='bar'?>
      Passing test.
      <?xmlif fi?>
    EOS
    assert_equal "Passing test.", pipe_output("#{bin}/xmlif foo=bar", (testpath/"test").read).strip
  end
end
