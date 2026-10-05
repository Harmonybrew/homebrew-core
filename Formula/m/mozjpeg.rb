class Mozjpeg < Formula
  desc "Improved JPEG encoder"
  homepage "https://github.com/mozilla/mozjpeg"
  url "https://github.com/mozilla/mozjpeg/archive/refs/tags/v4.1.5.tar.gz"
  sha256 "9fcbb7171f6ac383f5b391175d6fb3acde5e64c4c4727274eade84ed0998fcc1"
  license all_of: ["IJG", "Zlib", "BSD-3-Clause"]

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e56329dfda3a480d2bb4cc1bd3ee572b2ad232bf0fdb2d73ea6ef6e1a5d4fdd0"
  end

  keg_only "it conflicts with the standard libjpeg"

  depends_on "cmake" => :build
  # OHOS build recipe keeps nasm so the evaluated OHOS dependency set is unchanged.
  # Upstream now declares nasm only for Intel; skip it there on OHOS to avoid a duplicate.
  depends_on "nasm" => :build if OS.ohos?
  depends_on "libpng"

  on_intel do
    depends_on "nasm" => :build unless OS.ohos?
  end

  deny_network_access!

  def install
    args = std_cmake_args(install_libdir: lib)
    # Workaround to build with CMake 4
    args << "-DCMAKE_POLICY_VERSION_MINIMUM=3.5"
    system "cmake", "-S", ".", "-B", "build", *args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    system bin/"jpegtran", "-crop", "1x1",
                           "-transpose", "-optimize",
                           "-outfile", "out.jpg",
                           test_fixtures("test.jpg")
  end
end
