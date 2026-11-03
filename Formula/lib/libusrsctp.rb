class Libusrsctp < Formula
  desc "Portable SCTP userland stack"
  homepage "https://github.com/sctplab/usrsctp"
  license "BSD-3-Clause"
  compatibility_version 1
  head "https://github.com/sctplab/usrsctp.git", branch: "master"

  stable do
    url "https://github.com/sctplab/usrsctp/archive/refs/tags/0.9.5.0.tar.gz"
    sha256 "260107caf318650a57a8caa593550e39bca6943e93f970c80d6c17e59d62cd92"

    # Fix minimum required version to configure with CMake 4
    # Remove with `stable` block on next release.
    patch do
      url "https://github.com/sctplab/usrsctp/commit/7569d2ce1e8658534369ad9726ca62139211db84.patch?full_index=1"
      sha256 "6d37314f524ff301546f1e53b605dd276837a984545c6dc1cb21ad87cbd49f6b"
      type :backport
      resolves "https://github.com/sctplab/usrsctp/pull/724"
    end
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6165d4fa632555bee0041ace2d99ad1fd3f547f0828362ad043e81b92825829d"
  end

  depends_on "cmake" => :build

  deny_network_access!

  def install
    if OS.ohos?
      # OpenHarmony's musl libc lacks pthread_cancel(3), which upstream's
      # optional example programs use.  They are not installed, so skip them.
      system "cmake", "-S", ".", "-B", "build",
             "-Dsctp_build_shared_lib=ON",
             "-Dsctp_build_programs=OFF",
             *std_cmake_args
    else
      system "cmake", "-S", ".", "-B", "build", "-Dsctp_build_shared_lib=ON", *std_cmake_args
    end
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <unistd.h>
      #include <usrsctp.h>
      int main() {
        usrsctp_init(0, NULL, NULL);
        return 0;
      }
    C
    system ENV.cc, "test.c", "-L#{lib}", "-lusrsctp", "-lpthread", "-o", "test"
    system "./test"
  end
end
