class Pdfcrack < Formula
  desc "PDF files password cracker"
  homepage "https://pdfcrack.sourceforge.net/"
  url "https://downloads.sourceforge.net/project/pdfcrack/pdfcrack/pdfcrack-0.23/pdfcrack-0.23.tar.gz"
  sha256 "7fa9e363ebd0cff468cb1b3f85008bfed0b56cc6b14b033a42b131e2b32022c3"
  license "GPL-2.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "457c584a204028cb6b8d95102004aa66386a73ab7c5c8f8a346b635bc41a3838"
  end

  def install
    system "make", "all"
    bin.install "pdfcrack"
  end

  test do
    system bin/"pdfcrack", "--version"
  end
end
