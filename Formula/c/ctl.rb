class Ctl < Formula
  desc "Programming language for digital color management"
  homepage "https://github.com/aces-aswf/CTL"
  url "https://github.com/ampas/CTL/archive/refs/tags/ctl-1.5.5.tar.gz"
  sha256 "b6a36ac31e0a79224216e4fc41b56982939cec7a1afd4e80165cec3f1c37d265"
  license "AMPAS"
  head "https://github.com/aces-aswf/CTL.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ab3f38ef82456fdc2ea30d4c210cc8b7f1b391f3d44b90c4419c57f72927f76a"
  end

  depends_on "cmake" => :build
  # aces_container was dropped upstream, but the OpenHarmony build still relies on it;
  # guard it so non-OHOS deps match upstream while OHOS evaluation stays unchanged.
  depends_on "aces_container" if OS.ohos?
  depends_on "imath"
  depends_on "libtiff"
  depends_on "openexr"

  deny_network_access!

  def install
    system "cmake", "-S", ".", "-B", "build",
                    "-DBUILD_SHARED_LIBS=ON",
                    "-DCMAKE_INSTALL_RPATH=#{rpath}",
                    "-DCTL_BUILD_TESTS=OFF",
                    *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    assert_match "transforms an image", shell_output("#{bin}/ctlrender -help", 1)
  end
end
