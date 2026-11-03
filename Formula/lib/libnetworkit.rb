class Libnetworkit < Formula
  desc "NetworKit is an OS-toolkit for large-scale network analysis"
  homepage "https://networkit.github.io"
  url "https://github.com/networkit/networkit/archive/refs/tags/11.2.2.tar.gz"
  sha256 "04fffd0f801a91524a6dc2643f7d262e79600b086e4688bcb1b7988b2b5448dd"
  license "MIT"

  livecheck do
    formula "networkit"
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0f34b0c176f912b8a8cfce5f43b9453ed0a34df211fb0e39b0cbb830ac6e5696"
  end

  depends_on "cmake" => :build

  if OS.ohos?
    # OpenHarmony's Clang does not ship a usable OpenMP runtime in the
    # default loader path; use the OHOS libomp bottle for the runtime.
    depends_on "libomp"
  end

  depends_on "tlx"
  depends_on "ttmath"

  on_macos do
    depends_on "libomp"
  end

  deny_network_access!

  def install
    # OpenHarmony's libc++ 15 ships the C++20 ranges algorithms but gates
    # them behind _LIBCPP_ENABLE_EXPERIMENTAL. Enable them so NetworKit's
    # std::ranges::sort/shuffle calls compile. This does not affect ABI.
    if OS.ohos?
      ENV.append "CXXFLAGS", "-D_LIBCPP_ENABLE_EXPERIMENTAL"
    end

    system "cmake", "-S", ".", "-B", "build",
                    "-DNETWORKIT_EXT_TLX=#{formula_opt_prefix("tlx")}",
                    "-DNETWORKIT_CXX_STANDARD=20",
                    *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.cpp").write <<~CPP
      #include <networkit/graph/Graph.hpp>
      int main()
      {
        // Try to create a graph with five nodes
        NetworKit::Graph g(5);
        return 0;
      }
    CPP
    omp_flags = OS.mac? ? ["-I#{formula_opt_include("libomp")}"] : []
    if OS.ohos?
      # Graph.hpp uses the same gated ranges algorithms, and libomp is keg-only,
      # so pass both flags explicitly when compiling the test.
      system ENV.cxx, "-std=c++20", "-D_LIBCPP_ENABLE_EXPERIMENTAL", "test.cpp",
                      "-L#{lib}", "-lnetworkit", "-o", "test", "-I#{formula_opt_include("libomp")}"
    else
      system ENV.cxx, "-std=c++20", "test.cpp", "-L#{lib}", "-lnetworkit", "-o", "test", *omp_flags
    end
    system "./test"
  end
end
