class CBlosc < Formula
  desc "Blocking, shuffling and loss-less compression library"
  homepage "https://www.blosc.org/"
  url "https://github.com/Blosc/c-blosc/archive/refs/tags/v1.21.6.tar.gz"
  sha256 "9fcd60301aae28f97f1301b735f966cc19e7c49b6b4321b839b4579a0c156f38"
  license "BSD-3-Clause"

  depends_on "cmake" => :build

  # Update minimal cmake version
  # Remove on next release.
  patch do
    url "https://github.com/Blosc/c-blosc/commit/051b9d2cb9437e375dead8574f66d80ebce47bee.patch?full_index=1"
    sha256 "756460f653877c12575889f20640605ecc2e49ab72583fba62f59642098fcd63"
    type :backport
  end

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
