class CBlosc < Formula
  desc "Blocking, shuffling and loss-less compression library"
  homepage "https://www.blosc.org/"
  url "https://github.com/Blosc/c-blosc/archive/refs/tags/v1.21.7.tar.gz"
  sha256 "3c81252accfeeabd236fa219a8bf564c4feed9feb7a3291c227b03a00adb976f"
  license "BSD-3-Clause"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c89fc4094e5d39fc396f816249d6fd63d44bc822d7f5d3491ea6b62c3559b4d8"
  end

  depends_on "cmake" => :build

  if OS.ohos?
    # OHOS's <sys/time.h> does not pull in <time.h>, so CLOCK_MONOTONIC is
    # undeclared in the benchmark source unless the header is included.
    patch do
      file "Patches/c-blosc/0001-ohos-include-time-header.patch"
    end
  end

  deny_network_access!

  def install
    system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.cpp").write <<~CPP
      #include <blosc.h>
      int main() {
        blosc_init();
        return 0;
      }
    CPP
    system ENV.cc, "test.cpp", "-I#{include}", "-L#{lib}", "-lblosc", "-o", "test"
    system "./test"
  end
end
