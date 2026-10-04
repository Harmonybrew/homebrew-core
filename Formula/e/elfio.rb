class Elfio < Formula
  desc "Header-only C++ library for reading and generating ELF files"
  homepage "https://serge1.github.io/ELFIO"
  url "https://github.com/serge1/ELFIO/archive/refs/tags/Release_3.12.tar.gz"
  sha256 "e4ebc9ce3d6916461bc3e7765bb45e6210f0a9b93978bf91e59b05388c024489"
  license "MIT"
  head "https://github.com/serge1/ELFIO.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "04b22e138bb6ae03f5beeefbe371a7600bea6805cb03afff97cc455ea6d1f68b"
  end

  depends_on "cmake" => :build

  deny_network_access!

  def install
    system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.cpp").write <<~CPP
      #include <elfio/elfio.hpp>

      using namespace ELFIO;

      int main(int argc, char** argv) {
        elfio reader;
        return 0;
      }
    CPP
    system ENV.cxx, "test.cpp", "-o", "test", "-I#{include}", "-std=c++17"
    system "./test"
  end
end
