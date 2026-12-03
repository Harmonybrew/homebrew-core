class Nuitka < Formula
  include Language::Python::Virtualenv

  desc "Python compiler written in Python"
  homepage "https://nuitka.net"
  url "https://files.pythonhosted.org/packages/38/52/f88a5b22183c26483ea6853971531e2576794a889aa6283faf4c75f89b33/nuitka-4.4.1.tar.gz"
  sha256 "217fe3dcf4c9a7a946286c48a3e539517674298af8d42975b47576b3adedbf17"
  license "AGPL-3.0-only"
  head "https://github.com/Nuitka/Nuitka.git", branch: "develop"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3b00e0f8efd9b1634974c707aad10372bae395308874042684e044510cfcf164"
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
