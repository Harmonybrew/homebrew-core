class Vvdec < Formula
  desc "Fraunhofer Versatile Video Decoder"
  homepage "https://www.hhi.fraunhofer.de/en/departments/vca/technologies-and-solutions/h266-vvc.html"
  url "https://github.com/fraunhoferhhi/vvdec/archive/refs/tags/v3.3.0.tar.gz"
  sha256 "8b09dbd3e3ea76972a6a2fb59e96b81a9c953f414e69f8a1b5a23eeca5bc2600"
  license "BSD-3-Clause-Clear"
  head "https://github.com/fraunhoferhhi/vvdec.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c3ef49e6ac6e82931f49a3a8fb3be592f1bc90c7b85b470f9a29161299e4f833"
  end

  depends_on "cmake" => :build

  allow_network_access! :test

  def install
    if OS.ohos?
      # HarmonyOS: per-source `-march` runtime CPU detection is not usable, so disable
      # the ARM SIMD RDM path explicitly (unchanged tap behaviour on OHOS).
      extra_cmake_args = ["-DVVDEC_ENABLE_ARM_SIMD_RDM=OFF"]
    else
      # SIMD implementations behind the per-source `-march` flags are chosen at runtime.
      ENV.runtime_cpu_detection
      extra_cmake_args = []
    end

    system "cmake", "-S", ".", "-B", "build",
           "-DBUILD_SHARED_LIBS=1",
           "-DVVDEC_INSTALL_VVDECAPP=1",
           *extra_cmake_args,
           *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    resource "homebrew-test-video" do
      url "https://archive.org/download/testvideo_20230410_202304/test.vvc"
      sha256 "753261009b6472758cde0dee2c004ff712823b43e62ec3734f0f46380bec8e46"
    end

    resource("homebrew-test-video").stage testpath
    system bin/"vvdecapp", "-b", testpath/"test.vvc", "-o", testpath/"test.yuv"
    assert_path_exists testpath/"test.yuv"
  end
end
