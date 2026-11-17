class Kokkos < Formula
  desc "C++ Performance Portability Ecosystem for parallel execution and abstraction"
  homepage "https://kokkos.org"
  url "https://github.com/kokkos/kokkos/releases/download/5.3.0/kokkos-5.3.0.tar.gz"
  sha256 "f1875cacec93d4d4cbd6f391a38994abb67ccffea5ecee2b4be7a8191941ef88"
  license "Apache-2.0"
  compatibility_version 2
  head "https://github.com/kokkos/kokkos.git", branch: "develop"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1136482c258c4f934fc4042d89278b0bea2bbf84d6b914eb3d54e49ae70b4539"
  end

  depends_on "cmake" => :build
  depends_on "mdspan" => :no_linkage unless OS.ohos?

  on_macos do
    depends_on "libomp"
  end

  deny_network_access!

  def install
    args = %W[
      -DKokkos_ENABLE_OPENMP=ON
      -DKokkos_ENABLE_TESTS=OFF
      -DKokkos_ENABLE_EXAMPLES=OFF
      -DKokkos_ENABLE_BENCHMARKS=OFF
      -DKokkos_ENABLE_MDSPAN_EXTERNAL=#{OS.ohos? ? "OFF" : "ON"}
      -DBUILD_SHARED_LIBS=ON
      -DCMAKE_INSTALL_RPATH=#{rpath}
    ]

    if OS.ohos?
      # There is no mdspan formula for OpenHarmony yet, so use the copy bundled
      # in the Kokkos tarball. FetchContent is limited to that local directory
      # and cannot download anything.
      args += %w[
        -DHOMEBREW_ALLOW_FETCHCONTENT=ON
        -DFETCHCONTENT_FULLY_DISCONNECTED=ON
      ]
    end

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    # Remove Homebrew shim references from installed files
    inreplace bin/"kokkos_launch_compiler", Superenv.shims_path, ""
    inreplace lib/"cmake/Kokkos/KokkosConfigCommon.cmake", Superenv.shims_path, ""
  end

  test do
    (testpath/"minimal.cpp").write <<~CPP
      #include <Kokkos_Core.hpp>
      int main() {
        Kokkos::initialize();
        Kokkos::finalize();
        return 0;
      }
    CPP

    # Platform-specific OpenMP linking flags
    extra_args = if OS.mac?
      %W[-Xpreprocessor -fopenmp -I#{formula_opt_include("libomp")} -L#{formula_opt_lib("libomp")} -lomp]
    else
      # Linux - use GCC's built-in OpenMP
      %w[-fopenmp]
    end

    system ENV.cxx, "minimal.cpp", "-std=c++20", "-I#{include}", "-L#{lib}", "-lkokkoscore", *extra_args, "-o", "test"
    system "./test"
  end
end
