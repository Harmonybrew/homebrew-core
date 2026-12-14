class Nuitka < Formula
  include Language::Python::Virtualenv

  desc "Python compiler written in Python"
  homepage "https://nuitka.net"
  url "https://files.pythonhosted.org/packages/98/10/23da3bb108ddadd64dca0f6d8f5ddf2a483f1bb2804aff45d1ff6bcbb9f3/nuitka-4.4.3.tar.gz"
  sha256 "e6fbbd2890b697befcc974d8afbd699d0e5d25c1960cd8a7461a0297fdaa6950"
  license "AGPL-3.0-only"
  head "https://github.com/Nuitka/Nuitka.git", branch: "develop"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "76512b27c8c98d1c4aa732544f23d73c64006090c03d0b0ddf4829e847433812"
  end

  depends_on "ccache"
  depends_on "python@3.15"

  on_linux do
    depends_on "patchelf"
  end

  if OS.ohos?
    # musl's ldd exits non-zero for extension modules whose Python symbols are
    # provided by the interpreter executable; Nuitka 4.4 treats that as fatal.
    patch do
      file "Patches/nuitka/0001-ohos-ldd-musl-relocations.patch"
    end
  end

  def install
    virtualenv_install_with_resources
    man1.install buildpath.glob("doc/*.1")
  end

  test do
    (testpath/"test.py").write <<~PYTHON
      def talk(message):
          return "Talk " + message

      def main():
          print(talk("Hello World"))

      if __name__ == "__main__":
          main()
    PYTHON
    assert_match "Talk Hello World", shell_output("#{libexec}/bin/python test.py")
    system bin/"nuitka", "--onefile", "-o", "test", "test.py"
    assert_match "Talk Hello World", shell_output("./test")
  end
end
