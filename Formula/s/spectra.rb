class Spectra < Formula
  desc "Header-only C++ library for large scale eigenvalue problems"
  homepage "https://spectralib.org"
  url "https://github.com/yixuan/spectra/archive/refs/tags/v1.2.0.tar.gz"
  sha256 "fdfccacba1c77d9b4ffefae7258c760c99e3c8a2823ca87ea5b11a50d297a73b"
  license "MPL-2.0"
  head "https://github.com/yixuan/spectra.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f6073ffd8eabde3e0346f3b54a0630bd624878f1286a0d5500946e31a32f173a"
  end

  depends_on "cmake" => :build
  depends_on "eigen"

  def install
    system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    pkgshare.install "examples/DavidsonSymEigs_example.cpp" => "test.cpp"
  end

  test do
    system ENV.cxx, pkgshare/"test.cpp", "-std=c++14",
           "-I#{formula_opt_include("eigen")/"eigen3"}", "-I#{include}", "-o", "test"

    macos_expected = <<~EOS
      5 Eigenvalues found:
      999.971
       999.04
      997.993
      997.009
      996.023
    EOS

    linux_expected = <<~EOS
      5 Eigenvalues found:
      999.996
      998.952
       997.96
      996.972
      995.967
    EOS

    if OS.mac?
      assert_equal macos_expected, shell_output(testpath/"test")
    elsif OS.ohos?
      # OHOS is aarch64, which yields slightly different floating-point
      # eigenvalues than the Linux x86_64 reference output.
      output = shell_output(testpath/"test")
      assert_equal "5 Eigenvalues found:", output.lines.first.strip
      expected = linux_expected.lines.drop(1).map(&:to_f)
      actual = output.lines.drop(1).map(&:to_f)
      assert_equal expected.length, actual.length
      expected.zip(actual).each do |exp, act|
        assert_in_delta exp, act, 0.1
      end
    else
      assert_equal linux_expected, shell_output(testpath/"test")
    end
  end
end
