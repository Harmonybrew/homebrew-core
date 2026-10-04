class Jemalloc < Formula
  desc "Implementation of malloc emphasizing fragmentation avoidance"
  homepage "https://jemalloc.net/"
  url "https://github.com/jemalloc/jemalloc/releases/download/5.4.0/jemalloc-5.4.0.tar.bz2"
  sha256 "200776fac271093e7c2f21edd6d62657ecd2be578d9328633f2a86bfa6ef4f1d"
  license "BSD-2-Clause"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7a176a7b42300a37201c08677b8bba9ca8329b3c919a79e6c0c63a3d6bfe4894"
  end

  head do
    url "https://github.com/jemalloc/jemalloc.git", branch: "dev"

    depends_on "autoconf" => :build
    depends_on "docbook-xsl" => :build
  end

  if OS.ohos?
    # OpenHarmony's musl accepts sbrk(0) but never moves the program break, so
    # the DSS can never satisfy an allocation and jemalloc falls back to mmap.
    # jemalloc 5.4.0 added a test that insists on a real DSS allocation, which
    # therefore cannot pass on this platform; the patch skips it when the
    # allocation did not come from the DSS.
    patch do
      file "Patches/jemalloc/0001-skip-dss-real-sbrk-test.patch"
    end
  end

  def install
    args = %W[
      --disable-debug
      --prefix=#{prefix}
    ]
    if OS.ohos?
      # OpenHarmony's musl already provides malloc, so build jemalloc with a
      # `je_` symbol prefix to avoid clashing with the system allocator. The
      # C++ bindings do not build with the OHOS SDK toolchain, so disable them.
      args << "--with-jemalloc-prefix=je_"
      args << "--disable-cxx"
    else
      args << "--with-jemalloc-prefix="
    end
    # Keep in sync with upstream: jemalloc's own configure already guesses 16
    # for aarch64 Linux, but upstream passes it explicitly as well.
    args << "--with-lg-page=16" if Hardware::CPU.arm64? && OS.linux?

    if build.head?
      args << "--with-xslroot=#{formula_opt_prefix("docbook-xsl")}/docbook-xsl"
      system "./autogen.sh", *args
      system "make", "dist"
    else
      system "./configure", *args
    end

    system "make"
    # Do not run checks with Xcode 15, they fail because of
    # overly eager optimization in the new compiler:
    # https://github.com/jemalloc/jemalloc/issues/2540
    # Reported to Apple as FB13209585
    # On OpenHarmony the Xcode check does not apply, so the tests always run.
    system "make", "check" if OS.ohos? || DevelopmentTools.clang_build_version < 1500
    system "make", "install"
  end

  test do
    # Match the symbol prefix configured above (`je_` on OpenHarmony).
    symbol_prefix = OS.ohos? ? "je_" : ""
    (testpath/"test.c").write <<~C
      #include <stdlib.h>
      #include <jemalloc/jemalloc.h>

      int main(void) {

        for (size_t i = 0; i < 1000; i++) {
            // Leak some memory
            #{symbol_prefix}malloc(i * 100);
        }

        // Dump allocator statistics to stderr
        #{symbol_prefix}malloc_stats_print(NULL, NULL, NULL);
      }
    C
    system ENV.cc, "test.c", "-L#{lib}", "-ljemalloc", "-o", "test"
    system "./test"
  end
end
