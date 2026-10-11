class CppHttplib < Formula
  desc "C++ header-only HTTP/HTTPS server and client library"
  homepage "https://yhirose.github.io/cpp-httplib/"
  url "https://github.com/yhirose/cpp-httplib/archive/refs/tags/v0.60.1.tar.gz"
  sha256 "f42fc046e55f968a9dd43b272251f033b08538d3e359235608f980f551053215"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0b8ddd224635f8aa9411ffff67ec1c58463d22c89cd519d16848459db0e4ca46"
  end

  depends_on "cmake" => :build
  depends_on "openssl@4" => :build

  on_linux do
    depends_on "zlib-ng-compat" => :build
  end

  # NOTE(ohos): upstream marks this formula as failing with Apple clang <= 13
  # (build 1300), but the referenced `request.matches = {}` error no longer
  # exists in 0.56.0 and OpenHarmony only ships the OHOS clang toolchain. The
  # upstream guard is therefore dropped on OHOS; it is kept for other platforms.
  unless OS.ohos?
    fails_with :clang do
      build 1300
      cause <<~EOS
        include/httplib.h:5278:19: error: no viable overloaded '='
        request.matches = {};
        ~~~~~~~~~~~~~~~ ^ ~~
      EOS
    end
  end

  allow_network_access! :test

  def install
    # Set args for consistent dependencies used in generated CMake config
    args = %w[
      -DHTTPLIB_REQUIRE_OPENSSL=ON
      -DHTTPLIB_REQUIRE_ZLIB=ON
      -DHTTPLIB_USE_BROTLI_IF_AVAILABLE=OFF
    ]

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"server.cpp").write <<~CPP
      #include <httplib.h>
      using namespace httplib;

      int main(void) {
        Server svr;

        svr.Get("/hi", [](const Request &, Response &res) {
          res.set_content("Hello World!", "text/plain");
        });

        svr.listen("0.0.0.0", 8080);
      }
    CPP
    (testpath/"client.cpp").write <<~CPP
      #include <httplib.h>
      #include <iostream>
      using namespace httplib;
      using namespace std;

      int main(void) {
        Client cli("localhost", 8080);
        if (auto res = cli.Get("/hi")) {
          cout << res->status << endl;
          cout << res->get_header_value("Content-Type") << endl;
          cout << res->body << endl;
          return 0;
        } else {
          return 1;
        }
      }
    CPP
    system ENV.cxx, "server.cpp", "-I#{include}", "-lpthread", "-std=c++11", "-o", "server"
    system ENV.cxx, "client.cpp", "-I#{include}", "-lpthread", "-std=c++11", "-o", "client"

    spawn "./server"
    sleep 3
    assert_match "Hello World!", shell_output("./client")
  end
end
