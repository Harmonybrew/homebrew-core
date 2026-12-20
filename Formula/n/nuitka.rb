class Nuitka < Formula
  include Language::Python::Virtualenv

  desc "Python compiler written in Python"
  homepage "https://nuitka.net"
  url "https://files.pythonhosted.org/packages/f2/00/b1b9661c006976e88b393032a6b6e8a21ec564222eefb7cf8b875fc63c28/nuitka-4.4.4.tar.gz"
  sha256 "9bd3f93943d96f2688a25a23879560c4aa0b95c9c4b8033f88f718669273c4e5"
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
