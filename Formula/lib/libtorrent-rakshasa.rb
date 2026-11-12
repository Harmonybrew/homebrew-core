class LibtorrentRakshasa < Formula
  desc "BitTorrent library with a focus on high performance"
  homepage "https://github.com/rakshasa/libtorrent"
  url "https://github.com/rakshasa/libtorrent/archive/refs/tags/v0.16.28.tar.gz"
  sha256 "2957ac68b8450fb78220b05ab17facfc1f6baa25d820182eeb4baa3db740cdc8"
  license "GPL-2.0-or-later"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "fb752a5dbaaa7e5a01cd99f2dd777a8936fd0acaf490d0ea223333cbe1f0cf7b"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build
  depends_on "pkgconf" => :build
  depends_on "openssl@4"

  uses_from_macos "curl"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  conflicts_with "libtorrent-rasterbar", because: "both use the same libname"

  if OS.ohos?
    # OHOS ships Clang 15 with libc++ 15, which does not yet implement all
    # C++20 features used upstream. Replace lambda captures of structured
    # bindings with ordinary locals, and replace the ranges heap/view helpers
    # with their pre-ranges standard-library equivalents.
    patch do
      file "Patches/libtorrent-rakshasa/0001-ohos-clang15-structured-binding-compat.patch"
    end

    patch do
      file "Patches/libtorrent-rakshasa/0002-ohos-clang15-ranges-compat.patch"
    end
  end

  def install
    system "autoreconf", "--force", "--install", "--verbose"
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make"
    system "make", "install"
  end

  test do
    (testpath/"test.cpp").write <<~CPP
      #include <iostream>#{"  "}
      #include <torrent/runtime/runtime.h>
      int main(void)
      {
        std::cout << torrent::runtime::version() << std::endl;
        return 0;
      }
    CPP
    system ENV.cxx, "-std=c++17", "test.cpp", "-o", "test", "-L#{lib}", "-ltorrent"
    assert_match version.to_s, shell_output("./test").strip
  end
end
