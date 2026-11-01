class Smake < Formula
  desc "Portable make program with automake features"
  homepage "https://codeberg.org/schilytools/schilytools"
  url "https://codeberg.org/schilytools/schilytools/archive/2024-03-21.tar.gz"
  sha256 "fd3db00278caecd94b3802e1f903bf235a7137511ac0a450b31d855e3a52917b"
  license "CDDL-1.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0f0e50284147431e9f428b2beb3c61800bf921c0610fede9aea59381ae37a637"
  end

  def install
    cd "psmake" do
      system "./MAKE-all"
    end

    cd "libschily" do
      system "../psmake/smake"
    end

    cd "smake" do
      system "../psmake/smake"
    end

    cd "man" do
      system "../psmake/smake"
    end

    bin.install Dir.glob("smake/OBJ/*/smake")
    man1.install Dir.glob("smake/OBJ/*/*/*.1")
    man5.install Dir.glob("man/man5/OBJ/*/*/*.5")
    prefix.install "CDDL.Schily.txt"
  end

  test do
    system bin/"smake", "-version"
  end
end
