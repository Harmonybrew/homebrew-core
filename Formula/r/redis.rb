class Redis < Formula
  desc "Persistent key-value database, with built-in net interface"
  homepage "https://redis.io/"
  url "https://download.redis.io/releases/redis-8.12.0.tar.gz"
  sha256 "b0100a879b2d45dc97d8fda941127609d648f8913008db1b65a2f72a8ae36c8b"
  license all_of: [
    "AGPL-3.0-only", # modules: VectorSimilarity, LibMR
    "Apache-2.0", # modules: ScalableVectorSearch, cpu_features, friso, cndict
    "BSD-2-Clause", # deps/jemalloc, deps/linenoise, src/lzf*, deps/tre, deps/xxhash, modules: bloom
    "BSD-3-Clause", # modules: libevent, hiredis, readies, snowball, stemmers
    "BSL-1.0", # deps/fpconv, modules: boost, eve, dragonbox, fast_double_parser
    # BlocksRuntime is NCSA OR MIT; this build selects MIT and installs its notice.
    "MIT", # deps/lua, modules: fmt, spdlog, robin-map, tomlplusplus, fast_float, t-digest-c, libnu, libuv, miniz
    { any_of: ["CC0-1.0", "BSD-2-Clause"] }, # deps/hdr_histogram
    any_of: ["Artistic-1.0-Perl", "GPL-1.0-or-later"], # modules: phonetics
  ]
  compatibility_version 1
  head "https://github.com/redis/redis.git", branch: "unstable"

  livecheck do
    url "https://download.redis.io/releases/"
    regex(/href=.*?redis[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "cf4a6453b0356114f055836f3539b9e54874c3b946e02a2bcfb49c721f94c52a"
  end

  if OS.ohos?
    # BlocksRuntime is statically linked into Redis modules that use Blocks.
    resource "blocksruntime" do
      url "https://github.com/mackyle/blocksruntime/archive/9cc93ae2b58676c23fd02cf0c686fa15b7a3ff81.tar.gz"
      sha256 "bc67a12c9bfdf2dd73ce395db5e1a5288388c03dfb622ff67324971f9dfd86ba"
    end
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "cmake" => :build
  depends_on "coreutils" => :build
  depends_on "libtool" => :build
  depends_on "lld" => :build if OS.ohos?
  depends_on "pkgconf" => :build if OS.ohos?
  depends_on "python@3.15" => :build if OS.ohos?
  depends_on "rust" => :build
  depends_on "openssl@4"
  depends_on "zstd"

  uses_from_macos "llvm" => :build
  uses_from_macos "python" => :build

  on_macos do
    depends_on "make" => :build # RediSearch needs Make 4.0+
  end

  conflicts_with "valkey", because: "both install `redis-*` binaries"

  # OHOS/musl does not provide glibc's `program_invocation_name` and is missing the
  # pthread cancellation APIs used by src/threads_mngr.c, so this tap-only patch adds
  # OHOS fallbacks.
  if OS.ohos?
    patch do
      file "Patches/redis/0001-support-ohos.patch"
    end
  end

  def prepare_ohos_build
    return [] unless OS.ohos?

    # OHOS dependencies and modules are built with Homebrew LLVM. Carry its
    # shared libc++ runtime privately so the SDK's older libc++ is not mixed in.
    llvm = formula_opt_prefix("llvm")
    libcxx = llvm/"lib/aarch64-linux-ohos"
    libcxx_runtime = lib/"redis"
    libcxx_runtime.mkpath
    cp libcxx/"libc++_shared.so", libcxx_runtime/"libc++_shared.so"

    blocks_runtime = buildpath/"blocksruntime"
    resource("blocksruntime").stage do
      blocks_runtime.install "BlocksRuntime"
      cp "config.h", blocks_runtime/"BlocksRuntime/config.h"
      (prefix/"LICENSES").install blocks_runtime/"BlocksRuntime/LICENSE.TXT" => "BlockRuntime.txt"
      prefix.install blocks_runtime/"BlocksRuntime/CREDITS.TXT" => "CREDITS-BlockRuntime.txt"
    end
    blocks_runtime /= "BlocksRuntime"
    cd blocks_runtime do
      system formula_opt_bin("llvm")/"clang", "-fblocks", "-fPIC", "-c", "runtime.c", "data.c"
      system formula_opt_bin("llvm")/"llvm-ar", "rcs", "libBlocksRuntime.a", "runtime.o", "data.o"
    end

    # jemalloc's configure bypasses superenv and otherwise selects the SDK's
    # LLVM 15 binutils, which cannot read objects emitted by Homebrew LLVM 23.
    ENV["AR"] = formula_opt_bin("llvm")/"llvm-ar"
    ENV["NM"] = formula_opt_bin("llvm")/"llvm-nm"
    ENV["RANLIB"] = formula_opt_bin("llvm")/"llvm-ranlib"
    ENV["PYTHON"] = formula_opt_bin("python@3.15")/"python3"
    ENV["PYTHON3"] = ENV["PYTHON"]
    ENV["MYPY"] = ENV["PYTHON"]
    ENV.append "CPPFLAGS", "-I#{formula_opt_include("openssl@4")} -I#{formula_opt_include("zstd")}"
    ENV.append "CFLAGS",
               "-fblocks -I#{blocks_runtime}/include " \
               "-I#{formula_opt_include("openssl@4")} -I#{formula_opt_include("zstd")}"
    ENV.append "CXXFLAGS", "-include string -stdlib=libc++ -I#{llvm}/include/c++/v1"
    ENV["CPATH"] = [
      blocks_runtime,
      formula_opt_include("openssl@4"),
      formula_opt_include("zstd"),
      HOMEBREW_PREFIX/"include",
    ].join(":")
    ENV["LIBRARY_PATH"] = [
      libcxx_runtime,
      blocks_runtime,
      formula_opt_lib("openssl@4"),
      HOMEBREW_PREFIX/"lib",
    ].join(":")
    ENV.append "LDFLAGS",
               "-fuse-ld=lld -L#{libcxx} -L#{libcxx_runtime} -L#{blocks_runtime} " \
               "-lBlocksRuntime " \
               "-Wl,-rpath,#{libcxx_runtime} -Wl,-rpath,#{formula_opt_lib("openssl@4")} " \
               "-Wl,-rpath,#{formula_opt_lib("zstd")} -Wl,--no-as-needed -lc++_shared"
    ENV["ZSTD_SYS_USE_PKG_CONFIG"] = "1"

    inreplace "modules/redisearch/src/deps/libuv/src/unix/thread.c",
              "#include <limits.h>",
              <<~C
                #include <limits.h>

                #if defined(__OHOS__)
                int pthread_getaffinity_np(pthread_t, size_t, cpu_set_t *);
                int pthread_setaffinity_np(pthread_t, size_t, const cpu_set_t *);
                #endif
              C

    # RedisJSON pins redis-module-rs 2.1.3, whose default-feature nix
    # dependency assumes a complete glibc API surface. RedisSearch already
    # uses the same crate without those features, which builds on OHOS.
    inreplace "modules/redisjson/src/Cargo.toml",
              /tag = "v2\.1\.3"/,
              'rev = "a808377ffde496d2cb8bcf26ee76a52080da9d89"'

    [
      "OPENSSL_PREFIX=#{formula_opt_prefix("openssl@4")}",
      "MYPY=#{ENV["MYPY"]}",
      "PYTHON=#{ENV["PYTHON"]}",
      "PYTHON3=#{ENV["PYTHON3"]}",
      "CC_FLAGS.linux=-fblocks",
      "LD_FLAGS.linux=-L#{libcxx_runtime} -L#{blocks_runtime} " \
      "-lBlocksRuntime " \
      "-Wl,-rpath,#{formula_opt_lib("openssl@4")} -Wl,-rpath,#{formula_opt_lib("zstd")}",
    ]
  end

  def install
    # VectorSimilarity selects its SIMD kernels at runtime via cpu_features.
    ENV.runtime_cpu_detection

    if OS.ohos?
      ohos_args = prepare_ohos_build
      system "gmake", "deploy", "PREFIX=#{prefix}", "CC=#{ENV.cc}",
             "BUILD_TLS=yes", "BUILD_COMPRESSION=yes", "REDISEARCH_GENERATE_HEADERS=0",
             "IGNORE_MISSING_DEPS=1", "LTO=0",
             *ohos_args
    else
      system "gmake", "deploy", "PREFIX=#{prefix}", "CC=#{ENV.cc}", "BUILD_TLS=yes",
             "BUILD_COMPRESSION=yes", "REDISEARCH_GENERATE_HEADERS=0", "IGNORE_MISSING_DEPS=1", "LTO=0"
    end

    %w[run db/redis log].each { |p| (var/p).mkpath }

    # Fix up default conf file to match our paths
    inreplace "redis.conf" do |s|
      s.gsub! "/var/run/redis_6379.pid", var/"run/redis.pid"
      s.gsub! "dir ./", "dir #{var}/db/redis/"
      s.sub!(/^bind .*$/, "bind 127.0.0.1 ::1")
      s.gsub! "#{lib}/redis/modules", "#{opt_lib}/redis/modules"
    end

    etc.install "redis.conf"
    etc.install "sentinel.conf" => "redis-sentinel.conf"
  end

  post_install_steps do
    # The modules are plugins that redis opens rather than links against, it checks that
    # an execute bit is set and fails otherwise.
    set_permissions "redis/modules/*", "0755", base: :lib
  end

  service do
    run [opt_bin/"redis-server", etc/"redis.conf"]
    keep_alive true
    error_log_path var/"log/redis.log"
    log_path var/"log/redis.log"
    working_dir var
  end

  test do
    system bin/"redis-server", "--test-memory", "2"
    %w[run db/redis log].each { |p| assert_path_exists var/p, "#{var}/#{p} doesn't exist!" }

    # Test that all modules can be loaded
    %w[redisbloom.so rejson.so redisearch.so redistimeseries.so].each do |file|
      output = shell_output("#{bin}/redis-server --loadmodule #{lib}/redis/modules/#{file} --test-memory 2 2>&1", 1)
      assert_match(/Module.*loaded from/, output)
    end
  end
end
