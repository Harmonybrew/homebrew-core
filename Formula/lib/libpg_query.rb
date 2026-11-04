class LibpgQuery < Formula
  desc "C library for accessing the PostgreSQL parser outside of the server environment"
  homepage "https://github.com/pganalyze/libpg_query"
  url "https://github.com/pganalyze/libpg_query/archive/refs/tags/18.1.0.tar.gz"
  sha256 "2d3486cf6a9d3955b53e66235db39d62b54216c820cd392ab66dc842c5b1316d"
  license all_of: ["BSD-3-Clause", "PostgreSQL"]
  compatibility_version 2

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "9cbf1d2899d9ee06e3816a1d94da307b2391add8efa576d6f54df92d51f013bf"
  end

  if OS.ohos?
    # OHOS uses musl libc with a 128-key pthread limit, and its AArch64 clang
    # does not enable SVE.  The 18.1.0 tarball's extracted AArch64 popcount
    # unit also lacks its Neon/SVE bodies, so use the portable popcount path
    # and create the thread-exit key only once.
    patch do
      file "Patches/libpg_query/0001-ohos-portable-popcount.patch"
    end
    patch do
      file "Patches/libpg_query/0002-ohos-pthread-exit-key-once.patch"
    end
  end

  def install
    # Turn off strlcpy(), it is working only if glibc 2.38+ on Linux.
    if OS.linux?
      inreplace "src/postgres/include/pg_config.h",
                "#define HAVE_DECL_STRLCPY 1",
                "#define HAVE_DECL_STRLCPY 0"
    end

    system "make"
    system "make", "install", "prefix=#{prefix}"
    include.install "postgres_deparse.h"
    pkgshare.install "examples"
  end

  test do
    cp pkgshare/"examples/simple.c", testpath
    system ENV.cc, "simple.c", "-o", "test", "-L#{lib}", "-lpg_query"
    assert_match "stmts", shell_output("./test")
  end
end
