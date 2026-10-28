class Lmfit < Formula
  desc "C library for Levenberg-Marquardt minimization and least-squares fitting"
  homepage "https://jugit.fz-juelich.de/mlz/lib/lmfit"
  url "https://jugit.fz-juelich.de/mlz/lib/lmfit/-/archive/v11.0.1/lmfit-v11.0.1.tar.bz2"
  sha256 "f4bdadcf959261c7dfc93402012493ae2ff307caed3418badde202a59a680d18"
  license "BSD-2-Clause"
  compatibility_version 1

  bottle do
    rebuild 2
    sha256 cellar: :any_skip_relocation, arm64_ohos: "9ddb4949fcf06268f820e0ce730f3605cf6045d081651f2be5942c3b0d3ca940"
  end

  depends_on "cmake" => :build

  deny_network_access!

  def install
    system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    pkgshare.install "demo/curve1.c"
  end

  test do
    system ENV.cc, pkgshare/"curve1.c", "-I#{include}", "-L#{lib}", "-llmfit", "-o", "test"
    assert_match "converged  (the relative error in the sum of squares is at most tol)", shell_output("./test")
  end
end
