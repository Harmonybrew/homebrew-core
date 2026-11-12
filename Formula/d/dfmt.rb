class Dfmt < Formula
  desc "Formatter for D source code"
  homepage "https://github.com/dlang-community/dfmt"
  url "https://github.com/dlang-community/dfmt.git",
      tag:      "v0.15.2",
      revision: "d8e43e23eca0aa32f064fe7efe8e74a9efa8018e"
  license "BSL-1.0"
  head "https://github.com/dlang-community/dfmt.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "eb7bafe54d440733911b2683de416bf03d7d8b7ef958ac90e3a5cd78d2e9e708"
  end

  depends_on "ldc" => :build

  def install
    system "make", "ldc"
    bin.install "bin/dfmt"
    bash_completion.install "bash-completion/completions/dfmt"
  end

  test do
    (testpath/"test.d").write <<~D
      import std.stdio; void main() { writeln("Hello, world without explicit compilations!"); }
    D

    expected = <<~D
      import std.stdio;

      void main()
      {
          writeln("Hello, world without explicit compilations!");
      }
    D

    system bin/"dfmt", "-i", "test.d"

    assert_equal expected, (testpath/"test.d").read
  end
end
