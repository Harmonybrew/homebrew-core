class PerconaServer < Formula
  desc "Drop-in MySQL replacement"
  homepage "https://www.percona.com"
  url "https://downloads.percona.com/downloads/Percona-Server-9.7/Percona-Server-9.7.1-1/source/tarball/percona-server-9.7.1-1.tar.gz"
  sha256 "cfa835f66b415a46e64420d515096281f42a7bcf189bda0f6c434ea5a55d63ee"
  license "BSD-3-Clause"
  compatibility_version 1

  livecheck do
    url "https://www.percona.com/wp-admin/admin-ajax.php", post_form: {
      action:     "percona_downloads",
      product_id: "Percona-Server-#{version.major_minor}",
    }
    regex(/^Percona-Server-v?(\d+(?:[.-]\d+)+)$/i)
    strategy :json do |json, regex|
      json.dig("data", "versions")&.filter_map do |version|
        # Convert a version like 1.2.3-4.0 to 1.2.3-4 (but leave a version like
        # 1.2.3-4.5 as-is).
        version[regex, 1]&.sub(/(-\d+)\.0$/, '\1')
      end
    end
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "63da96ff6781456cbc4207a068f02e73a26fd467b5a47a6d4060836272c776f8"
  end

  depends_on "bison" => :build
  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "abseil"
  depends_on "icu4c@79"
  depends_on "libfido2"
  depends_on "lz4"
  depends_on "openldap" # Needs `ldap_set_urllist_proc`, not provided by LDAP.framework
  depends_on "openssl@4"
  depends_on "protobuf"
  depends_on "zlib-ng-compat" # Zlib 1.2.13+
  depends_on "zstd"

  uses_from_macos "curl"
  uses_from_macos "cyrus-sasl"
  uses_from_macos "krb5"
  uses_from_macos "libedit"

  on_linux do
    depends_on "patchelf" => :build
    depends_on "llvm" => :build if OS.ohos?
    depends_on "lld" => :build if OS.ohos?
    depends_on "rpcsvc-proto" => :build if OS.ohos?
    depends_on "libtirpc"
  end

  conflicts_with "mariadb", "mysql", because: "percona, mariadb, and mysql install the same binaries"

  # https://github.com/percona/percona-server/blob/8.4/cmake/os/Linux.cmake
  fails_with :gcc do
    version "9"
    cause "Requires GCC 10 or newer"
  end

  # Backport commit from MySQL to fix build on newer Clang
  patch do
    url "https://github.com/mysql/mysql-server/commit/b006e3af4b6b1b6f7fdf7b91a00c6293c4f292b1.patch?full_index=1"
    sha256 "e99e7e63d8581cbfb513a2dd43f36f8da0e3c1bf26e512156847c1036280adf3"
    type :backport
  end

  # Apply Debian's MySQL 9.7 patch to fix build with OpenSSL 4
  patch do
    url "https://salsa.debian.org/mariadb-team/mysql/-/raw/ac6576612c0afddccebf939fccedacc3b97db567/debian/patches/support-openssl4.patch"
    sha256 "fd0eb6d47ce5aaef43e58240d9884d04b1ee30fd3c57395b405d9400ae136a02"
    type :unofficial
  end

  # Patch out check for Homebrew `boost`.
  # This should not be necessary when building inside `brew`.
  # https://github.com/Homebrew/homebrew-test-bot/pull/820
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/7098708d6cb65944b841c910a445259b4d34fab0/Patches/mysql/remove-boost-check.diff"
    sha256 "bbc1ab33918bd02a183951f3244c60bb53017274d53b22951118a51b9c29f8ea"
    type :unofficial
  end

  if OS.ohos?
    # OpenHarmony's musl libc provides the DNS SRV APIs directly.
    patch do
      file "Patches/percona-server/0001-ohos-dns-srv.patch"
    end

    # OHOS reports the main executable's path instead of an empty dlpi_name.
    patch do
      file "Patches/percona-server/0002-ohos-build-id-main-object.patch"
    end

    # musl does not implement POSIX thread cancellation.
    patch do
      file "Patches/percona-server/0003-ohos-no-pthread-cancel.patch"
    end

    # Build-time keyword generation does not need ICU's C++ ABI.
    patch do
      file "Patches/percona-server/0004-ohos-keyword-generator.patch"
    end

    # RapidJSON rejects the ambiguous integer constructors used by the host cache.
    patch do
      file "Patches/percona-server/0005-ohos-strict-integer-conversions.patch"
    end

    # Avoid passing ICU C++ objects across the static libc++/shared ICU ABI.
    patch do
      file "Patches/percona-server/0006-ohos-icu-c-api.patch"
    end

    # Adapt to musl gaps: no timelocal(), strverscmp(), pthread cancellation
    # state, getpass(), and no glibc's uint/__uint64_t/timeval by default.
    patch do
      file "Patches/percona-server/0007-ohos-musl-compat.patch"
    end

    # The OpenHarmony sysroot ships no libatomic; the UUID component links
    # without it because aarch64 has inline atomics.
    patch do
      file "Patches/percona-server/0008-ohos-no-libatomic.patch"
    end

    # libc++ 23 no longer includes <iterator> transitively for std::back_inserter.
    patch do
      file "Patches/percona-server/0009-ohos-libcxx23-compat.patch"
    end
  end

  def datadir
    var/"mysql"
  end

  def install
    # Remove bundled libraries other than explicitly allowed below.
    # `boost` and `rapidjson` must use bundled copy due to patches.
    # `lz4` is still needed due to xxhash.c used by mysqlgcs
    keep = %w[
      boost coredumper duktape jwt-cpp libbacktrace libcno
      libkmip lz4 opensslpp rapidjson unordered_dense xxhash
    ]
    (buildpath/"extra").each_child { |dir| rm_r(dir) unless keep.include?(dir.basename.to_s) }

    # Find Homebrew OpenLDAP instead of the macOS framework
    inreplace "cmake/ldap.cmake", "NAMES ldap_r ldap", "NAMES ldap"

    # `pthread_self` is only pulled in by a `HAVE_SCHED_GETCPU`-guarded include
    inreplace "storage/rocksdb/ib_ut0counter.h", "#include <cstdint>", "#include <cstdint>\n#include <pthread.h>"

    # Disable ABI checking
    inreplace "cmake/abi_check.cmake", "RUN_ABI_CHECK 1", "RUN_ABI_CHECK 0" if OS.linux?

    if OS.ohos?
      # OHOS dependencies such as ICU, protobuf and abseil are ELF DSOs whose
      # DT_NEEDED entries request libc++_shared.so. Build a private runtime from
      # the `llvm` formula used for this build so the executable and every DSO use
      # the same libc++ version instead of also loading the host's older runtime.
      libcxx_static = formula_opt_prefix("llvm")/"lib/aarch64-linux-ohos"
      libcxx_runtime = lib/"percona-server"
      libcxx_runtime.mkpath

      # libc++_static already contains the libc++abi objects; adding libc++abi
      # separately here produces duplicate runtime symbols.
      system formula_opt_bin("llvm")/"clang++",
             "-shared", "-fPIC", "-fuse-ld=lld", "-nostdlib++",
             "-Wl,--whole-archive",
             libcxx_static/"libc++_static.a", libcxx_static/"libunwind.a",
             "-Wl,--no-whole-archive", "-lc",
             "-Wl,-soname,libc++_shared.so",
             "-o", libcxx_runtime/"libc++_shared.so"

      # OHOS libc exports the pthread affinity functions but omits their
      # declarations from pthread.h. Use lookup at runtime so older systems that
      # do not export them still fail gracefully, then fall back to sched_* for
      # the current thread only.
      (buildpath/"ohos-pthread-affinity.h").write <<~EOS
        #ifndef HARMONYBREW_OHOS_PTHREAD_AFFINITY_H
        #define HARMONYBREW_OHOS_PTHREAD_AFFINITY_H

        #include <dlfcn.h>
        #include <errno.h>
        #include <pthread.h>
        #include <sched.h>
        #include <sys/syscall.h>
        #include <unistd.h>

        namespace harmonybrew_ohos_compat {

        using getaffinity_fn =
            int (*)(pthread_t, size_t, cpu_set_t *);
        using setaffinity_fn =
            int (*)(pthread_t, size_t, const cpu_set_t *);

        // sched_* take a kernel TID, whereas pthread_t is opaque.
        inline int current_tid() {
          return static_cast<int>(syscall(SYS_gettid));
        }

        inline int pthread_getaffinity_np(pthread_t thread, size_t cpusetsize,
                                          cpu_set_t *cpuset) {
          // Avoid a link-time dependency on symbols unavailable in older OHOS.
          static const auto real = reinterpret_cast<getaffinity_fn>(
              dlsym(RTLD_DEFAULT, "pthread_getaffinity_np"));
          if (real != nullptr) {
            return real(thread, cpusetsize, cpuset);
          }
          // pthread_t cannot be safely converted to a TID for other threads.
          if (pthread_equal(thread, pthread_self()) == 0) {
            return ENOTSUP;
          }
          return sched_getaffinity(current_tid(), cpusetsize, cpuset) == 0
                     ? 0
                     : errno;
        }

        inline int pthread_setaffinity_np(pthread_t thread, size_t cpusetsize,
                                          const cpu_set_t *cpuset) {
          // Prefer the platform implementation when it is available.
          static const auto real = reinterpret_cast<setaffinity_fn>(
              dlsym(RTLD_DEFAULT, "pthread_setaffinity_np"));
          if (real != nullptr) {
            return real(thread, cpusetsize, cpuset);
          }
          // The sched_* fallback can only target the calling thread.
          if (pthread_equal(thread, pthread_self()) == 0) {
            return ENOTSUP;
          }
          return sched_setaffinity(current_tid(), cpusetsize, cpuset) == 0
                     ? 0
                     : errno;
        }

        }  // namespace harmonybrew_ohos_compat

        #define pthread_getaffinity_np \
          harmonybrew_ohos_compat::pthread_getaffinity_np
        #define pthread_setaffinity_np \
          harmonybrew_ohos_compat::pthread_setaffinity_np

        #endif
      EOS

      # Make the private runtime the first match for every Homebrew-compiled
      # target. The three CMake flags below extend that RUNPATH to executables,
      # shared libraries and loadable modules.
      ENV.append "LDFLAGS", "-L#{libcxx_runtime} -Wl,-rpath,#{libcxx_runtime}"

      # The OHOS SDK headers do not expose these standard declarations in some
      # translation units. Include the affinity shim here as well.
      ENV.append "CXXFLAGS",
                 "-include new -include cstdlib -include sys/time.h " \
                 "-include #{buildpath}/ohos-pthread-affinity.h"

      # The Alpine branch already has the res_init/res_search fallback needed by
      # musl; select it for OHOS in addition to the CMake feature-detection patch.
      inreplace "libmysql/dns_srv.cc", "#ifdef LINUX_ALPINE",
                "#if defined(LINUX_ALPINE) || defined(__OHOS__)"
    end

    icu4c = deps.find { |dep| dep.name.match?(/^icu4c(@\d+)?$/) }
                .to_formula
    # -DINSTALL_* are relative to `CMAKE_INSTALL_PREFIX` (`prefix`)
    args = %W[
      -DCOMPILATION_COMMENT=Homebrew
      -DDEFAULT_CHARSET=utf8mb4
      -DDEFAULT_COLLATION=utf8mb4_0900_ai_ci
      -DINSTALL_DOCDIR=share/doc/#{name}
      -DINSTALL_INCLUDEDIR=include/mysql
      -DINSTALL_INFODIR=share/info
      -DINSTALL_MANDIR=share/man
      -DINSTALL_MYSQLSHAREDIR=share/mysql
      -DINSTALL_PLUGINDIR=lib/percona-server/plugin
      -DMYSQL_DATADIR=#{datadir}
      -DSYSCONFDIR=#{etc}
      -DBISON_EXECUTABLE=#{formula_opt_bin("bison")}/bison
      -DOPENSSL_ROOT_DIR=#{formula_opt_prefix("openssl@4")}
      -DWITH_ICU=#{icu4c.opt_prefix}
      -DWITH_SYSTEM_LIBS=ON
      -DWITH_EDITLINE=system
      -DWITH_FIDO=system
      -DWITH_LZ4=system
      -DWITH_PROTOBUF=system
      -DWITH_SSL=system
      -DWITH_ZLIB=system
      -DWITH_ZSTD=system
      -DWITH_MYSQL_SERVER_TELEMETRY=OFF
      -DWITH_MYSQL_CLIENT_TELEMETRY=OFF
      -DWITH_UNIT_TESTS=OFF
      -DROCKSDB_BUILD_ARCH=#{ENV.effective_arch}
      -DALLOW_NO_ARMV81A_CRYPTO=ON
      -DALLOW_NO_SSE42=ON
    ]
    args << "-DROCKSDB_DISABLE_AVX2=ON" if build.bottle?
    args << "-DWITH_KERBEROS=system" unless OS.mac?

    if OS.ohos?
      # hmdfs does not support Unix domain socket files. Compile both MySQL and
      # X Plugin defaults into /data/storage/el2/base/files, which is on hmfs.
      args << "-DMYSQL_UNIX_ADDR=/data/storage/el2/base/files/mysql.sock"
      args << "-DMYSQLX_UNIX_ADDR=/data/storage/el2/base/files/mysqlx.sock"

      # rpcsvc-proto is keg-only, so pass the generator path instead of relying
      # on FIND_PROGRAM to discover it through PATH.
      args << "-DRPCGEN_EXECUTABLE=#{formula_opt_bin("rpcsvc-proto")}/rpcgen"

      # Enable the OHOS-specific CMake branches used by the local patches.
      args << "-DHARMONYBREW_OHOS=ON"

      # The OpenHarmony sysroot ships no libatomic, and aarch64's inline atomics
      # cover the UUID component that links it explicitly.
      args << "-DNO_LIBATOMIC=ON"

      args << "-DCMAKE_EXE_LINKER_FLAGS=-L#{libcxx_runtime} -Wl,-rpath,#{libcxx_runtime}"
      args << "-DCMAKE_SHARED_LINKER_FLAGS=-L#{libcxx_runtime} -Wl,-rpath,#{libcxx_runtime}"
      args << "-DCMAKE_MODULE_LINKER_FLAGS=-L#{libcxx_runtime} -Wl,-rpath,#{libcxx_runtime}"
    end

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    cd prefix/"mysql-test" do
      test_args = ["--vardir=#{buildpath}/mysql-test-vardir"]
      # For Linux, disable failing on warning: "Setting thread 31563 nice to 0 failed"
      # Docker containers lack CAP_SYS_NICE capability by default.
      test_args << "--nowarnings" if OS.linux?
      system "./mysql-test-run.pl", "check", *test_args
    ensure
      status_log_file = buildpath/"mysql-test-vardir/log/main.status/status.log"
      logs.install status_log_file if status_log_file.exist?
    end

    # Remove the tests directory
    rm_r(prefix/"mysql-test")

    # Fix up the control script and link into bin.
    inreplace prefix/"support-files/mysql.server",
              /^(PATH=".*)(")/,
              "\\1:#{HOMEBREW_PREFIX}/bin\\2"
    bin.install_symlink prefix/"support-files/mysql.server"

    # Install my.cnf that binds to 127.0.0.1 by default
    (buildpath/"my.cnf").write <<~INI
      # Default Homebrew MySQL server config
      [mysqld]
      # Only allow connections from localhost
      bind-address = 127.0.0.1
      mysqlx-bind-address = 127.0.0.1
    INI
    etc.install "my.cnf"
  end

  post_install_steps do
    if_path_exists "/etc/{my.cnf,mysql/my.cnf}" do
      warn "A system my.cnf may interfere with a Homebrew-built server starting correctly."
    end
    init_data_dir "mysql", using: :mysql, base: :var
  end

  def caveats
    if OS.ohos?
      <<~EOS
        A "/etc/my.cnf" or "/etc/mysql/my.cnf" from another install may interfere
        with a Homebrew-built server starting up correctly.

        OpenHarmony does not provide `brew services`. To start Percona Server manually run:
            #{opt_bin}/mysqld --daemonize --basedir=#{opt_prefix} --datadir=#{var}/mysql

        Do not pass `--user`: the server runs as the current OHOS sandbox user
        (the process UID), and the database `root` account is separate from it.

        We've installed your Percona Server database without a root password. To secure it run:
            mysql_secure_installation

        Percona Server is configured to only allow connections from localhost by default

        To connect run:
            mysql -u root
      EOS
    else
      <<~EOS
        We've installed your MySQL database without a root password. To secure it run:
            mysql_secure_installation

        MySQL is configured to only allow connections from localhost by default

        To connect run:
            mysql -u root
      EOS
    end
  end

  unless OS.ohos?
    service do
      run [opt_bin/"mysqld_safe", "--datadir=#{var}/mysql"]
      keep_alive true
      working_dir var/"mysql"
    end
  end

  test do
    (testpath/"mysql").mkpath
    (testpath/"tmp").mkpath

    port = free_port
    socket = testpath/"mysql.sock"
    if OS.ohos? && File.directory?("/data/storage/el2/base/files")
      socket = Pathname.new("/data/storage/el2/base/files")/"mysql-test-#{Process.pid}.sock"
    end
    mysqld_args = %W[
      --no-defaults
      --mysqlx=OFF
      --user=#{OS.ohos? ? "root" : ENV["USER"]}
      --port=#{port}
      --socket=#{socket}
      --basedir=#{prefix}
      --datadir=#{testpath}/mysql
      --tmpdir=#{testpath}/tmp
    ]
    client_args = %W[
      --port=#{port}
      --socket=#{socket}
      --user=root
      --password=
    ]

    system bin/"mysqld", *mysqld_args, "--initialize-insecure"
    pid = spawn(bin/"mysqld", *mysqld_args)
    begin
      sleep 5
      output = shell_output("#{bin}/mysql #{client_args.join(" ")} --execute='show databases;'")
      assert_match "information_schema", output
    ensure
      system bin/"mysqladmin", *client_args, "shutdown"
      Process.kill "TERM", pid
      socket.unlink if OS.ohos? && socket.exist?
    end
  end
end
