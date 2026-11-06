class Scalapack < Formula
  desc "High-performance linear algebra for distributed memory machines"
  homepage "https://netlib.org/scalapack/"
  url "https://github.com/Reference-ScaLAPACK/scalapack/archive/refs/tags/v2.2.3.tar.gz"
  sha256 "5d93701eca663925e98010dd8d0f45fd79b2191d74e5afa5711d587370a8b9dd"
  license "BSD-3-Clause"
  compatibility_version 1
  head "https://github.com/Reference-ScaLAPACK/scalapack.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4ee791d240343e96c3345f9e3ec2b2b63bc2d2be6c21c50cef6f29b46535bc21"
  end

  depends_on "cmake" => :build
  depends_on "gcc" # for gfortran
  depends_on "open-mpi"
  depends_on "openblas"

  def install
    # Fix compile with newer Clang
    ENV.append_to_cflags "-Wno-implicit-function-declaration" if DevelopmentTools.clang_build_version >= 1403

    blas = "-L#{formula_opt_lib("openblas")} -lopenblas"
    system "cmake", "-S", ".", "-B", "build",
                    "-DBUILD_SHARED_LIBS=ON",
                    "-DBLAS_LIBRARIES=#{blas}",
                    "-DLAPACK_LIBRARIES=#{blas}",
                    *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    pkgshare.install "EXAMPLE"
  end

  test do
    # OpenHarmony test containers run as root, which prterun refuses by default.
    if OS.ohos? && Process.uid.zero?
      ENV["OMPI_ALLOW_RUN_AS_ROOT"] = "1"
      ENV["OMPI_ALLOW_RUN_AS_ROOT_CONFIRM"] = "1"
    end

    cp_r (pkgshare/"EXAMPLE").children, testpath

    %w[psscaex pdscaex pcscaex pzscaex].each do |name|
      system "mpif90", "#{name}.f", "pdscaexinfo.f", "-L#{opt_lib}", "-lscalapack", "-o", name
      assert_match(/INFO code returned by .* 0/, shell_output("mpirun --map-by :OVERSUBSCRIBE -np 4 ./#{name}"))
    end
  end
end
