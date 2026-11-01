class Wdiff < Formula
  desc "Display word differences between text files"
  homepage "https://www.gnu.org/software/wdiff/"
  url "https://ftpmirror.gnu.org/wdiff/wdiff-1.2.3.tar.gz"
  mirror "https://ftp.gnu.org/gnu/wdiff/wdiff-1.2.3.tar.gz"
  sha256 "29a4457eb0ed35c902e6732d71f25e1d6c7fe7fa0eda0fb6c371ed6779b49fd6"
  license "GPL-3.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c78c2a6b35c6a64a42e91dc3d59605e6616a79759dfd5d033b8ba85874d77369"
  end

  uses_from_macos "ncurses"

  on_macos do
    depends_on "gettext"
  end

  on_system :linux, macos: :ventura_or_newer do
    depends_on "texinfo" => :build
  end

  conflicts_with "montage", because: "both install an `mdiff` executable"

  def install
    system "./configure", "--enable-experimental", *std_configure_args
    system "make", "install"
  end

  test do
    a = testpath/"a.txt"
    a.write "The missing package manager for OS X"

    b = testpath/"b.txt"
    b.write "The package manager for OS X"

    output = shell_output("#{bin}/wdiff #{a} #{b}", 1)
    assert_equal "The [-missing-] package manager for OS X", output
  end
end
