class Folly < Formula
  desc "Collection of reusable C++ library artifacts developed at Facebook"
  homepage "https://github.com/meta/folly"
  url "https://github.com/meta/folly/archive/refs/tags/v2026.12.14.00.tar.gz"
  sha256 "87cf12bf04802351507e9da47633d14dc9bbca6c0bd293c7742d2d730543f6ee"
  license "Apache-2.0"
  compatibility_version 1
  head "https://github.com/meta/folly.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0822655d9020c7eda3d48521a820db4de238f19592ac54718e5856e056c33f97"
  end

  depends_on "cmake" => :build
  depends_on "fast_float" => :build
  depends_on "pkgconf" => :build
  depends_on "boost"
  depends_on "fmt"
  depends_on "gflags"
  depends_on "glog"
  depends_on "libevent"
  depends_on "libsodium"
  depends_on "lz4"
  depends_on "openssl@4"
  depends_on "snappy"
  depends_on "xz"
  depends_on "zstd"

  uses_from_macos "bzip2"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  deny_network_access!

  if OS.ohos?
    # OHOS uses musl libc, whose <elf.h> does not define __ELF_NATIVE_CLASS,
    # which folly's ELF symbolizer relies on. Derive it from the pointer size.
    patch do
      file "Patches/folly/0001-ohos-elf-native-class.patch"
    end

    # OHOS's libc++ 15 does not ship the C++20 <source_location> header
    # required by folly/result, so supply a compatibility header.
    patch do
      file "Patches/folly/0002-ohos-source-location.patch"
    end

    # OHOS's Clang 15 instantiates folly::Function's constrained assignment
    # operator while RecursiveStateHelper is still incomplete. Explicitly
    # deleting the already-implicitly-deleted copy assignment avoids that.
    patch do
      file "Patches/folly/0003-ohos-clang15-recursive-function.patch"
    end

    # OHOS's libc++ 15 lacks std::lexicographical_compare_three_way, which
    # folly's container three-way comparisons rely on. Provide a local
    # implementation and use it in the affected headers.
    patch do
      file "Patches/folly/0004-ohos-lexicographical-compare-three-way.patch"
    end
  end

  def install
    args = %w[
      -DFOLLY_USE_JEMALLOC=OFF
    ]

    if OS.ohos?
      # OHOS's libc++ 15 gates Ranges as incomplete, but folly's irange relies
      # on std::ranges::iota_view, which is implemented in that library.
      ENV.append "CXXFLAGS", "-I#{buildpath}/ohos-source-location -D_LIBCPP_ENABLE_EXPERIMENTAL"
    end

    system "cmake", "-S", ".", "-B", "build/shared",
                    "-DBUILD_SHARED_LIBS=ON",
                    "-DCMAKE_INSTALL_RPATH=#{rpath}",
                    *args, *std_cmake_args
    system "cmake", "--build", "build/shared"
    system "cmake", "--install", "build/shared"

    system "cmake", "-S", ".", "-B", "build/static",
                    "-DBUILD_SHARED_LIBS=OFF",
                    *args, *std_cmake_args
    system "cmake", "--build", "build/static"
    lib.install "build/static/libfolly.a", "build/static/folly/libfollybenchmark.a"

    # Keep the installed folly/result and folly/coro headers usable on OHOS.
    include.install "ohos-source-location/source_location" if OS.ohos?
  end

  test do
    (testpath/"test.cc").write <<~CPP
      #include <folly/FBVector.h>
      int main() {
        folly::fbvector<int> numbers({0, 1, 2, 3});
        numbers.reserve(10);
        for (int i = 4; i < 10; i++) {
          numbers.push_back(i * 2);
        }
        assert(numbers[6] == 12);
        return 0;
      }
    CPP
    system ENV.cxx, "-std=c++20", "test.cc", "-I#{include}", "-L#{lib}", "-lfolly", "-o", "test"
    system "./test"
  end
end
