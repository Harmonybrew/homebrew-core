class Wllvm < Formula
  include Language::Python::Virtualenv

  desc "Toolkit for building whole-program LLVM bitcode files"
  homepage "https://pypi.org/project/wllvm/"
  url "https://files.pythonhosted.org/packages/4b/df/31d7519052bc21d0e9771e9a6540d6310bfb13bae7dacde060d8f647b8d3/wllvm-1.3.1.tar.gz"
  sha256 "3e057a575f05c9ecc8669a8c4046f2bfdf0c69533b87b4fbfcabe0df230cc331"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2d68a556bba7f345d6f3bcc9a969a50003cd7b20d711a46592338a508bf9fc5d"
  end

  depends_on "llvm" => :test
  depends_on "python@3.15"

  if OS.ohos?
    # OHOS ships LLVM binutils, whose objdump omits the file offset that
    # extract-bc needs, so read the section table with readelf instead.
    patch do
      file "Patches/wllvm/0001-ohos-readelf-section-offset.patch"
    end
  end

  def install
    virtualenv_install_with_resources
  end

  test do
    ENV.prepend_path "PATH", formula_opt_bin("llvm")
    (testpath/"test.c").write "int main() { return 0; }"

    with_env(LLVM_COMPILER: "clang") do
      system bin/"wllvm", testpath/"test.c", "-o", testpath/"test"
    end
    assert_path_exists testpath/".test.o"
    assert_path_exists testpath/".test.o.bc"

    system bin/"extract-bc", testpath/"test"
    assert_path_exists testpath/"test.bc"
  end
end
