class Libks < Formula
  desc "Foundational support for signalwire C products"
  homepage "https://github.com/signalwire/libks"
  url "https://github.com/signalwire/libks/archive/refs/tags/v2.1.0.tar.gz"
  sha256 "1e40d565e6a240eb3e767a50a759432ae1464ce1caa0116825d5d824e9a840ed"
  license all_of: [
    "MIT",
    "BSD-3-Clause", # src/ks_hash.c
    "HPND",         # src/ks_pool.c
    :public_domain, # src/ks_utf8.c, src/ks_printf.c
  ]
  head "https://github.com/signalwire/libks.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8f955ba037bfd2a335a353ca3b55406d86734f9b7935d0bd4b94584b243f6c48"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "openssl@4"

  on_linux do
    depends_on "util-linux"
  end

  if OS.ohos?
    # OHOS uses musl libc, where libm, librt and libatomic are part of libc
    # rather than separate shared libraries.
    patch do
      file "Patches/libks/0001-ohos-libc-provides-libm.patch"
    end
  end

  def install
    args = ["-DWITH_PACKAGING=OFF"]
    # Tell the build that musl libc provides the math, rt and atomic symbols.
    args << "-DKS_PLAT_OHOS=ON" if OS.ohos?
    args << "-DUUID_ABS_LIB_PATH=#{MacOS.sdk_for_formula(self).path}/usr/lib/libSystem.tbd" if OS.mac?

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    # Part of https://github.com/signalwire/libks/blob/master/tests/testrealloc.c
    (testpath/"test.c").write <<~C
      #include <libks/ks.h>
      #include <assert.h>

      int main(void) {
        ks_pool_t *pool;
        uint32_t *buf = NULL;
        ks_init();
        ks_pool_open(&pool);
        buf = (uint32_t *)ks_pool_alloc(pool, sizeof(uint32_t) * 1);
        assert(buf != NULL);
        ks_pool_free(&buf);
        ks_pool_close(&pool);
        ks_shutdown();
        return 0;
      }
    C

    system ENV.cc, "test.c", "-o", "test",
           "-I#{include}/libks2", "-I#{formula_opt_include("openssl@4")}",
           "-L#{lib}", "-L#{formula_opt_lib("openssl@4")}", "-lks2"
    system "./test"
  end
end
