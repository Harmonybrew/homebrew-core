class AcesContainer < Formula
  desc "Reference implementation of SMPTE ST2065-4"
  homepage "https://github.com/aces-aswf/aces_container"
  url "https://github.com/aces-aswf/aces_container/archive/refs/tags/v1.0.2.tar.gz"
  sha256 "cbbba395d2425251263e4ae05c4829319a3e399a0aee70df2eb9efb6a8afdbae"
  license "AMPAS"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "07b78bca7c2348da79dc23e30b825584814ca38155eddc2163f5ebd98871be82"
  end

  deprecate! date: "2026-06-05", because: :repo_archived, replacement_formula: "openimageio"
  disable! date: "2027-06-05", because: :repo_archived, replacement_formula: "openimageio"

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build

  deny_network_access!

  def install
    # Workaround for newer Clang. OHOS's Clang reports no Apple-style build
    # number, so the upstream version guard never matches there; include OHOS
    # explicitly rather than patching the narrowing sites in the sources.
    ENV.append_to_cflags "-Wno-c++11-narrowing" if DevelopmentTools.clang_build_version >= 1403 || OS.ohos?

    # Workaround to build with CMake 4
    args = %w[-DCMAKE_POLICY_VERSION_MINIMUM=3.5]

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.cpp").write <<~CPP
      #include "aces/aces_Writer.h"

      int main()
      {
          aces_Writer x;
          return 0;
      }
    CPP
    system ENV.cxx, "test.cpp", "-L#{lib}", "-lAcesContainer", "-o", "test"
    system "./test"
  end
end
