class Xmlsectool < Formula
  desc "Check schema validity and signature of an XML document"
  homepage "https://wiki.shibboleth.net/confluence/display/XSTJ3/xmlsectool+V3+Home"
  url "https://shibboleth.net/downloads/tools/xmlsectool/4.0.0/xmlsectool-4.0.0-bin.zip"
  sha256 "32a5fd3c92cddb7833249e22c97253fbbf02ae2dc0a385896e6e7ac1d1a77de4"
  license "Apache-2.0"
  revision 2

  livecheck do
    url "https://shibboleth.net/downloads/tools/xmlsectool/latest/"
    regex(/href=.*?xmlsectool[._-]v?(\d+(?:\.\d+)+)(?:-bin)?\.zip/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0131f26f38aa9aae3cda6e8130c8550508b16719ce0c59cfe22edee8db40dba8"
  end

  depends_on "openjdk"
  # HarmonyOS PC doesn't ship /bin/bash, so we need a Homebrew bash for the wrapper shebang
  depends_on "bash" if OS.ohos?

  def install
    prefix.install "doc/LICENSE.txt"
    rm_r("doc")
    libexec.install Dir["*"]
    # Fix shebang: HarmonyOS PC doesn't have /bin/bash
    if OS.ohos?
      inreplace libexec/"xmlsectool.sh", "#! /bin/bash", "#!#{Formula["bash"].opt_bin}/bash"
    end
    (bin/"xmlsectool").write_env_script "#{libexec}/xmlsectool.sh", JAVA_HOME: formula_opt_prefix("openjdk")
  end

  test do
    system bin/"xmlsectool", "--listAlgorithms"
  end
end
