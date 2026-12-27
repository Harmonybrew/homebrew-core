class Liblcf < Formula
  desc "Library for RPG Maker 2000/2003 games data"
  homepage "https://easyrpg.org/"
  url "https://easyrpg.org/downloads/player/0.8.2/liblcf-0.8.2.tar.xz"
  sha256 "af7c0c9c17fdaffce183da0bf151a52e5e3b649be85c738bab0aa138b09e1453"
  license "MIT"
  head "https://github.com/EasyRPG/liblcf.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c64c18114eba8fe8be2e2e4463feea55d7ddbc3a5c45f5264231b2e747787df4"
  end

  depends_on "cmake" => :build
  depends_on "icu4c@78"
  depends_on "inih"

  uses_from_macos "expat"

  deny_network_access!

  def install
    system "cmake", "-S", ".", "-B", "build",
                    "-DCMAKE_INSTALL_RPATH=#{rpath}",
                    "-DLIBLCF_UPDATE_MIMEDB=OFF",
                    *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.cpp").write <<~CPP
      #include "lcf/lsd/reader.h"
      #include <cassert>

      int main() {
        std::time_t const current = std::time(NULL);
        assert(current == lcf::LSD_Reader::ToUnixTimestamp(lcf::LSD_Reader::ToTDateTime(current)));
        return 0;
      }
    CPP
    system ENV.cxx, "test.cpp", "-std=c++17", "-I#{include}", "-L#{lib}", "-llcf",
      "-o", "test"
    system "./test"
  end
end
