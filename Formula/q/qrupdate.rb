class Qrupdate < Formula
  desc "Fast updates of QR and Cholesky decompositions"
  homepage "https://gitlab.mpi-magdeburg.mpg.de/koehlerm/qrupdate-ng"
  # The GitLab archive endpoint returns an anti-bot challenge page to
  # non-browser clients, so use the project's GitHub mirror instead.
  url "https://github.com/mpimd-csc/qrupdate-ng/archive/refs/tags/v1.3.1.tar.gz"
  sha256 "60135331193b79aba13de71dfb025bb8cd2508e64dabdea3442925a84e6c55ea"
  license "GPL-3.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "518a11823d99c8d0f446f0321d16982d919d2ca4d851118c148b7a3a09d05e77"
  end

  depends_on "cmake" => :build
  depends_on "gcc" # for gfortran
  depends_on "openblas"

  deny_network_access!

  def install
    ENV.fortran

    # CMake's Fortran/C interface probe requires matching GCC LTO versions.
    ENV.method("gcc-#{Formula["gcc"].version.major}").call if OS.linux?

    system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
    pkgshare.install "test/tch1dn.f90", "test/utils.f90"
  end

  test do
    system "gfortran", "-o", "test", pkgshare/"tch1dn.f90", pkgshare/"utils.f90",
                       "-fallow-argument-mismatch",
                       "-I#{include}/qrupdate",
                       "-L#{lib}", "-lqrupdate",
                       "-L#{formula_opt_lib("openblas")}", "-lopenblas"
    assert_match "PASSED   4     FAILED   0", shell_output("./test")
  end
end
