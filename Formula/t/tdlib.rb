class Tdlib < Formula
  desc "Cross-platform library for building Telegram clients"
  homepage "https://core.telegram.org/tdlib"
  url "https://github.com/tdlib/td/archive/refs/tags/v1.8.71.tar.gz"
  sha256 "ca92c4f7f984ca2105c7870d13cee5855a3f935a3d46c081ed9fd8a417d1c1ae"
  license "BSL-1.0"
  head "https://github.com/tdlib/td.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "468910ceb5df3c561a3e0bd4e75d000e9fbd214c23756f3ff6a49504027f9547"
  end

  depends_on "cmake" => :build
  depends_on "gperf" => :build
  # muslext supplies pthread_setaffinity_np/pthread_getaffinity_np, which musl libc does not declare.
  depends_on "muslext" if OS.ohos?
  depends_on "openssl@4"
  depends_on "readline"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  deny_network_access!

  def install
    if OS.ohos?
      ENV.append "CXXFLAGS", "-D_GNU_SOURCE -include muslext/pthread_affinity.h"
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      ENV.append "LIBS", "-lmuslext"
    end

    # Workaround to build with CMake 4
    args = %w[-DCMAKE_POLICY_VERSION_MINIMUM=3.5]
    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"tdjson_example.cpp").write <<~CPP
      #include "td/telegram/td_json_client.h"
      #include <iostream>

      int main() {
        void* client = td_json_client_create();
        if (!client) return 1;
        std::cout << "Client created: " << client;
        return 0;
      }
    CPP

    system ENV.cxx, "tdjson_example.cpp", "-L#{lib}", "-ltdjson", "-o", "tdjson_example"
    assert_match "Client created", shell_output("./tdjson_example")
  end
end
