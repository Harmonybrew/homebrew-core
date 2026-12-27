class Pdfcrack < Formula
  desc "PDF files password cracker"
  homepage "https://pdfcrack.sourceforge.net/"
  url "https://downloads.sourceforge.net/project/pdfcrack/pdfcrack/pdfcrack-0.23/pdfcrack-0.23.tar.gz"
  sha256 "7fa9e363ebd0cff468cb1b3f85008bfed0b56cc6b14b033a42b131e2b32022c3"
  license "GPL-2.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "aef0ec3affab32610c91eb419603fde355537cf73440db24c9436c395e07722b"
  end

  def install
    system "make", "all"
    bin.install "pdfcrack"
  end

  test do
    system bin/"pdfcrack", "--version"
  end
end
