class HowardHinnantDate < Formula
  desc "C++ library for date and time operations based on <chrono>"
  homepage "https://github.com/HowardHinnant/date"
  url "https://github.com/HowardHinnant/date/archive/refs/tags/v3.0.6.tar.gz"
  sha256 "19f393877190e346ecbded5df4bbbb9bbfcc5aa57008becafeaacf5ea32d210b"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "807cd053df5373542e1b4d5af87ac4ca40003c0bd009943fb81921427eadc9ee"
  end

  depends_on "cmake" => :build

  if OS.ohos?
    # OHOS does not guarantee an IANA zoneinfo tree or /etc/localtime. Teach
    # the library to use /etc/zoneinfo when present and to fall back to a
    # small UTC database shipped with this formula otherwise.
    patch do
      file "Patches/howard-hinnant-date/0001-ohos-tzdata-fallback.patch"
    end
  end

  def install
    args = %w[
      -DENABLE_DATE_TESTING=OFF
      -DUSE_SYSTEM_TZ_DB=ON
      -DBUILD_SHARED_LIBS=ON
      -DBUILD_TZ_LIB=ON
    ]

    if OS.ohos?
      # Point the patched library at the fallback database installed below.
      args << "-DDATE_OHOS_TZ_DIR=#{opt_pkgshare}/zoneinfo"
    end

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    if OS.ohos?
      # Install a minimal TZif database (UTC) for images without zoneinfo.
      # The first line is the TZif header, followed by one zero-offset type.
      tzif = "TZif\0" + ("\0" * 15) +
             [0, 0, 0, 0, 1, 4].pack("N6") +
             [0, 0, 0].pack("NCC") +
             "UTC\0"
      zoneinfo = pkgshare/"zoneinfo"
      (zoneinfo/"Etc").mkpath
      (zoneinfo/"UTC").binwrite(tzif)
      (zoneinfo/"Etc/UTC").binwrite(tzif)
    end
  end

  test do
    (testpath/"test.cpp").write <<~CPP
      #include "date/tz.h"
      #include <iostream>

      int main() {
        auto t = date::make_zoned(date::current_zone(), std::chrono::system_clock::now());
        std::cout << t << std::endl;
      }
    CPP
    system ENV.cxx, "test.cpp", "-std=c++1y", "-L#{lib}", "-ldate-tz", "-o", "test"
    system "./test"
  end
end
