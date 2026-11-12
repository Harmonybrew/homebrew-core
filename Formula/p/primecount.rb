class Primecount < Formula
  desc "Fast prime counting function program and C/C++ library"
  homepage "https://github.com/kimwalisch/primecount"
  url "https://github.com/kimwalisch/primecount/archive/refs/tags/v9.0.tar.gz"
  sha256 "0fcc2083a476708f5cf1728dc8a64be60d8f7ca1dc623039889e67f70da048eb"
  license "BSD-2-Clause"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a472eb1cb91db8a2169d0e8772fee2beed5c3430f408e8579c034f294271c139"
  end

  depends_on "cmake" => :build
  # OHOS's Clang ships OpenMP headers but not an install-prefix runtime.
  depends_on "libomp" if OS.ohos?
  depends_on "primesieve"

  on_macos do
    depends_on "libomp"
  end

  deny_network_access!

  def install
    if OS.ohos?
      # Link the keg-only libomp formula instead of the SDK's build-time copy,
      # and make the resulting libraries load it from its keg.
      libomp_lib = formula_opt_lib("libomp")
      system "cmake", "-S", ".", "-B", "build",
             "-DBUILD_SHARED_LIBS=ON",
             "-DBUILD_LIBPRIMESIEVE=OFF",
             "-DCMAKE_INSTALL_RPATH=#{rpath};#{rpath(source: lib, target: libomp_lib)}",
             "-DOpenMP_CXX_FLAGS=-fopenmp=libomp",
             "-DOpenMP_CXX_LIB_NAMES=omp",
             "-DOpenMP_omp_LIBRARY=#{libomp_lib}/libomp.so",
             *std_cmake_args
    else
      system "cmake", "-S", ".", "-B", "build", "-DBUILD_SHARED_LIBS=ON",
                                                "-DBUILD_LIBPRIMESIEVE=OFF",
                                                "-DCMAKE_INSTALL_RPATH=#{rpath}",
                                                *std_cmake_args
    end
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    assert_equal "37607912018\n", shell_output("#{bin}/primecount 1e12")
  end
end
