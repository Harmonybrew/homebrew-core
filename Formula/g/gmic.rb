class Gmic < Formula
  desc "Full-Featured Open-Source Framework for Image Processing"
  homepage "https://gmic.eu/"
  url "https://gmic.eu/get_file.php?file=source/gmic_4.1.0.tar.gz"
  sha256 "bf53c795c872ed8d16fa74de680c42fa5b4311f6a1bf2e62ab16714e2d81971a"
  license "CECILL-2.1"
  head "https://github.com/GreycLab/gmic.git", branch: "master"

  livecheck do
    url "https://gmic.eu/download.html"
    regex(/Latest\s+stable:.*?href=.*?gmic[._-]v?(\d+(?:\.\d+)+)\.t/im)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2f248702511e69a8f8f1ea21fbd9c23f10da883776d4eb9c05bf682581efa350"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "cimg"
  depends_on "fftw"
  depends_on "imath"
  depends_on "jpeg-turbo"
  # OHOS's Clang ships OpenMP headers but not an install-prefix runtime.
  depends_on "libomp" if OS.ohos?
  depends_on "libpng"
  depends_on "libtiff"
  depends_on "openexr"

  uses_from_macos "curl"

  on_macos do
    depends_on "libomp"
  end

  on_linux do
    depends_on "libx11"
    depends_on "zlib-ng-compat"
  end

  def install
    args = %W[
      -DCMAKE_EXE_LINKER_FLAGS=-Wl,-rpath,#{rpath}
      -DENABLE_DYNAMIC_LINKING=ON
      -DENABLE_FFMPEG=OFF
      -DENABLE_GRAPHICSMAGICK=OFF
      -DUSE_SYSTEM_CIMG=ON
    ]
    args << "-DENABLE_X=OFF" if OS.mac?

    if OS.ohos?
      libomp_lib = formula_opt_lib("libomp")
      args << "-DOpenMP_C_FLAGS=-fopenmp=libomp"
      args << "-DOpenMP_CXX_FLAGS=-fopenmp=libomp"
      args << "-DOpenMP_C_LIB_NAMES=omp"
      args << "-DOpenMP_CXX_LIB_NAMES=omp"
      args << "-DOpenMP_omp_LIBRARY=#{libomp_lib}/libomp.so"
      args << "-DCMAKE_BUILD_RPATH=#{libomp_lib}"
      args << "-DCMAKE_INSTALL_RPATH=#{rpath};#{rpath(source: lib, target: libomp_lib)}"
    end

    if OS.ohos?
      (buildpath/"ohos-pthread.h").write <<~EOS
        #define pthread_testcancel() ((void)0)
      EOS
      args << "-DCMAKE_CXX_FLAGS=-include #{buildpath}/ohos-pthread.h"
    end

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    %w[test.jpg test.png].each do |file|
      system bin/"gmic", test_fixtures(file)
    end
    system bin/"gmic", "-input", test_fixtures("test.jpg"), "rodilius", "10,4,400,16",
           "smooth", "60,0,1,1,4", "normalize_local", "10,16", "-output", testpath/"test_rodilius.jpg"
    assert_path_exists testpath/"test_rodilius.jpg"
  end
end
