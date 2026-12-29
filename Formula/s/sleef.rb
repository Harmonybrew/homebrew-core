class Sleef < Formula
  desc "SIMD library for evaluating elementary functions"
  homepage "https://sleef.org"
  url "https://github.com/shibatch/sleef/archive/refs/tags/3.9.0.tar.gz"
  sha256 "af60856abac08a3b5e72a8d156dd71fec1f7ac23de8ee67793f45f9edcdf0908"
  license "BSL-1.0"
  compatibility_version 1
  head "https://github.com/shibatch/sleef.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d241a57538a6649fca42e144f842c58c92d20b82b87e1ee08541f42977bfe364"
  end

  depends_on "cmake" => :build

  def install
    # Allow building SVE support for PyTorch.
    # TODO: Check in SLEEF 4.0 if SVE is disabled by default:
    # Ref: https://github.com/shibatch/sleef/discussions/673#discussioncomment-12610711
    # OHOS is arm64 Linux too, but its bottles keep runtime CPU detection
    # disabled, so only enable the upstream runtime CPU detection off OHOS.
    ENV.runtime_cpu_detection if OS.linux? && Hardware::CPU.arm? && !OS.ohos?

    system "cmake", "-S", ".", "-B", "build",
                    "-DSLEEF_BUILD_INLINE_HEADERS=TRUE",
                    "-DSLEEF_BUILD_SHARED_LIBS=ON",
                    "-DSLEEF_BUILD_TESTS=OFF",
                    "-DCMAKE_INSTALL_RPATH=#{rpath}",
                    *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include <math.h>
      #include <sleef.h>

      int main() {
          double a = M_PI / 6;
          printf("%.3f\\n", Sleef_sin_u10(a));
      }
    C
    system ENV.cc, "test.c", "-o", "test", "-I#{include}", "-L#{lib}", "-lsleef"
    assert_equal "0.500\n", shell_output("./test")
  end
end
