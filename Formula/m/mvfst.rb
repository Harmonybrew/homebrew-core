class Mvfst < Formula
  desc "QUIC transport protocol implementation"
  homepage "https://github.com/facebook/mvfst"
  url "https://github.com/facebook/mvfst/archive/refs/tags/v2026.11.09.00.tar.gz"
  sha256 "e58b3a0672fe83e5aa8100ed59dea8a9dfecd2ac7de1944e2d6f770191143113"
  license "MIT"
  compatibility_version 1
  head "https://github.com/facebook/mvfst.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "550b612b03a4eb284edacc1847dcf3c375b1ad237736377c200bf18ba2ec51f6"
  end

  depends_on "cmake" => [:build, :test]
  depends_on "googletest" => :test
  depends_on "double-conversion"
  depends_on "fizz"
  depends_on "fmt"
  depends_on "folly"
  depends_on "gflags"
  depends_on "glog"
  depends_on "openssl@4"

  allow_network_access! :test

  if OS.ohos?
    # The OHOS SDK's libc++ 15 keeps its incomplete <ranges> implementation
    # behind _LIBCPP_ENABLE_EXPERIMENTAL and does not provide the C++20
    # std::lexicographical_compare_three_way algorithm that folly headers use.
    patch do
      file "Patches/mvfst/0001-ohos-libcxx-cxx20-compat.patch"
    end
  end

  def install
    shared_args = ["-DBUILD_SHARED_LIBS=ON", "-DCMAKE_INSTALL_RPATH=#{rpath}"]
    shared_args << "-DCMAKE_SHARED_LINKER_FLAGS=-Wl,-undefined,dynamic_lookup -Wl,-dead_strip_dylibs" if OS.mac?

    if OS.ohos?
      # <ranges> is only exposed by the OHOS SDK libc++ with this macro, and
      # folly needs the missing three-way comparison algorithm force-included.
      ENV.append "CXXFLAGS", "-D_LIBCPP_ENABLE_EXPERIMENTAL"
      ENV.append "CXXFLAGS", "-include#{buildpath}/ohos/libcxx_compat.h"
    end

    system "cmake", "-S", ".", "-B", "_build", "-DBUILD_TESTS=OFF", *shared_args, *std_cmake_args
    system "cmake", "--build", "_build"
    system "cmake", "--install", "_build"

    # Ship the shim so consumers of the installed headers get the same
    # compatibility definitions as the library build and the test client.
    (include/"mvfst").install "ohos/libcxx_compat.h" if OS.ohos?
  end

  test do
    ENV.delete "CPATH"
    stable.stage testpath

    (testpath/"CMakeLists.txt").atomic_write <<~CMAKE
      cmake_minimum_required(VERSION 4.0)
      project(echo CXX)
      set(CMAKE_CXX_STANDARD 20)

      list(PREPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")
      find_package(fizz REQUIRED)
      find_package(gflags REQUIRED)
      find_package(GTest REQUIRED)
      find_package(mvfst REQUIRED)

      add_executable(echo
        quic/samples/echo/main.cpp
        quic/common/test/TestUtils.cpp
        quic/common/test/TestPacketBuilders.cpp
        quic/common/test/TestTransportUtils.cpp
      )
      target_link_libraries(echo mvfst::mvfst fizz::fizz_test_support GTest::gmock)
      target_include_directories(echo PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${OPENSSL_INCLUDE_DIR})
      set_target_properties(echo PROPERTIES BUILD_RPATH "#{lib};#{HOMEBREW_PREFIX}/lib")
    CMAKE

    ENV.append_path "CMAKE_PREFIX_PATH", formula_opt_prefix("openssl@4")
    if OS.ohos?
      # The test client includes folly/mvfst headers directly, so it needs the
      # same libc++ compatibility setup as the library build.
      ENV.append "CXXFLAGS", "-D_LIBCPP_ENABLE_EXPERIMENTAL"
      ENV.append "CXXFLAGS", "-include#{include}/mvfst/libcxx_compat.h"
    end
    system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    system "cmake", "--build", "build"

    server_port = free_port
    server_pid = spawn "./build/echo", "--mode", "server",
                                       "--host", "127.0.0.1", "--port", server_port.to_s
    sleep 5

    Open3.popen3(
      "./build/echo", "--mode", "client",
                "--host", "127.0.0.1", "--port", server_port.to_s
    ) do |stdin, _, stderr, w|
      stdin.write "Hello world!\n"
      Timeout.timeout(60) do
        stderr.each do |line|
          break if line.include? "Client received data=echo Hello world!"
        end
      end
      stdin.close
    ensure
      Process.kill "TERM", w.pid
    end
  ensure
    Process.kill "TERM", server_pid
  end
end
