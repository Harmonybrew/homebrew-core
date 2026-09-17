class Jemalloc < Formula
  desc "Implementation of malloc emphasizing fragmentation avoidance"
  homepage "https://jemalloc.net/"
  url "https://github.com/jemalloc/jemalloc/releases/download/5.4.0/jemalloc-5.4.0.tar.bz2"
  sha256 "200776fac271093e7c2f21edd6d62657ecd2be578d9328633f2a86bfa6ef4f1d"
  license "BSD-2-Clause"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e91e83f78b2bcb9794b709ce1eccfc6fa30b138c1ec40a53c4ebd22358a982bb"
  end

  head do
    url "https://github.com/jemalloc/jemalloc.git", branch: "dev"

    depends_on "autoconf" => :build
    depends_on "docbook-xsl" => :build
  end

  # OpenHarmony's musl accepts sbrk(0) but never moves the program break, so
  # the DSS can never satisfy an allocation and jemalloc falls back to mmap.
  # jemalloc 5.4.0 added a test that insists on a real DSS allocation, which
  # therefore cannot pass on this platform; the patch skips it when the
  # allocation did not come from the DSS.
  patch do
    file "Patches/jemalloc/0001-skip-dss-real-sbrk-test.patch"
  end

  def install
    args = %W[
      --disable-debug
      --prefix=#{prefix}
      --with-jemalloc-prefix=je_
      --disable-cxx
    ]
    # Keep in sync with upstream: jemalloc's own configure already guesses 16
    # for aarch64 Linux, but upstream passes it explicitly as well.
    args << "--with-lg-page=16" if Hardware::CPU.arm64? && OS.linux?

    if build.head?
      args << "--with-xslroot=#{Formula["docbook-xsl"].opt_prefix}/docbook-xsl"
      system "./autogen.sh", *args
      system "make", "dist"
    else
      system "./configure", *args
    end

    system "make"
    system "make", "check"
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdlib.h>
      #include <jemalloc/jemalloc.h>

      int main(void) {

        for (size_t i = 0; i < 1000; i++) {
            // Leak some memory
            je_malloc(i * 100);
        }

        // Dump allocator statistics to stderr
        je_malloc_stats_print(NULL, NULL, NULL);
      }
    C
    system ENV.cc, "test.c", "-L#{lib}", "-ljemalloc", "-o", "test"
    system "./test"
  end
end
