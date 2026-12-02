class LibtorrentRakshasa < Formula
  desc "BitTorrent library with a focus on high performance"
  homepage "https://github.com/rakshasa/libtorrent"
  url "https://github.com/rakshasa/libtorrent/archive/refs/tags/v0.16.29.tar.gz"
  sha256 "768beab0a37cf7a608bea4b5a73d07bc27e4f7e1429c566987680e5a8ca4bf43"
  license "GPL-2.0-or-later"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b3a44d169a0512469639c3752deca875d63f2680ffc5f9e26a765d59641e5b70"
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
