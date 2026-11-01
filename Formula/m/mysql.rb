class Mysql < Formula
  desc "Open source relational database management system"
  homepage "https://github.com/mysql/mysql-server"
  url "https://cdn.mysql.com/Downloads/MySQL-26.10/mysql-26.10.0.tar.gz"
  mirror "https://repo.mysql.com/apt/ubuntu/pool/mysql-innovation/m/mysql-community/mysql-community_26.10.0.orig.tar.gz"
  sha256 "984507622ddfa4d84ad23fc56ec5b5f18f4fda328af5a23e5f5b1a062301ea2c"
  license "GPL-2.0-only" => { with: "Universal-FOSS-exception-1.0" }
  compatibility_version 1

  livecheck do
    url "https://dev.mysql.com/downloads/mysql/?tpl=files&os=src",
        user_agent: :browser
    regex(/href=.*?mysql[._-](?:boost[._-])?v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "fab02470a9bcb01c0a4c3e9b0eac20c27d5ac366e6aedf57e0938d3a37891401"
  end

  depends_on "bison" => :build
  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "abseil"
  depends_on "icu4c@79"
  depends_on "lz4"
  depends_on "openssl@4"
  depends_on "protobuf"
  depends_on "zlib-ng-compat" # Zlib 1.2.13+
  depends_on "zstd"

  uses_from_macos "curl"
  uses_from_macos "cyrus-sasl"
  uses_from_macos "libedit"

  on_ventura :or_older do
    depends_on "llvm"
    fails_with :clang do
      cause <<~EOS
        std::string_view is not fully compatible with the libc++ shipped
        with ventura, so we need to use the LLVM libc++ instead.
      EOS
    end
  end

  on_linux do
    depends_on "patchelf" => :build
    depends_on "llvm" => :build if OS.ohos?
    depends_on "lld" => :build if OS.ohos?
    depends_on "rpcsvc-proto" => :build if OS.ohos?
    depends_on "libtirpc"
  end

  if OS.ohos?
    conflicts_with "mariadb", because: "both install the same binaries"
  else
    conflicts_with "mariadb", "percona-server", because: "both install the same binaries"
  end

  fails_with :gcc do
    version "12"
    cause "fails handling PROTOBUF_FUTURE_ADD_EARLY_WARN_UNUSED"
  end

  # Patch out check for Homebrew `boost`.
  # This should not be necessary when building inside `brew`.
  # https://github.com/Homebrew/homebrew-test-bot/pull/820
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/7098708d6cb65944b841c910a445259b4d34fab0/Patches/mysql/remove-boost-check.diff"
    sha256 "bbc1ab33918bd02a183951f3244c60bb53017274d53b22951118a51b9c29f8ea"
    type :unofficial
  end

  # Use `my_char_traits`, as libc++ 19 removed `std::char_traits<unsigned char>`.
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/7098708d6cb65944b841c910a445259b4d34fab0/Patches/mysql/innobase-char_traits.diff"
    sha256 "be7abeb27c8135f717b8f46b9623be144ccc544310ab1de76e40dd330540223c"
    type :unofficial
  end

  if OS.ohos?
    # OpenHarmony's musl libc provides the DNS SRV APIs directly.
    patch do
      file "Patches/mysql/0001-ohos-dns-srv.patch"
    end

    # OHOS reports the main executable's path instead of an empty dlpi_name.
    patch do
      file "Patches/mysql/0002-ohos-build-id-main-object.patch"
    end

    # musl does not implement POSIX thread cancellation.
    patch do
      file "Patches/mysql/0003-ohos-no-pthread-cancel.patch"
    end

    # Build-time keyword generation does not need ICU's C++ ABI.
    patch do
      file "Patches/mysql/0004-ohos-keyword-generator.patch"
    end

    # RapidJSON rejects the ambiguous integer constructors used by the host cache.
    patch do
      file "Patches/mysql/0005-ohos-strict-integer-conversions.patch"
    end

    # Avoid passing ICU C++ objects across the static libc++/shared ICU ABI.
    patch do
      file "Patches/mysql/0006-ohos-icu-c-api.patch"
    end
  end

  def datadir
    var/"mysql"
  end

  def icu4c = deps.map(&:name).find { |dep| dep.start_with?("icu4c@") }

  def openssl = deps.map(&:name).find { |dep| dep.start_with?("openssl@") }

  def install
    # Remove bundled libraries other than explicitly allowed below.
    # `boost` and `rapidjson` must use bundled copy due to patches.
    # `lz4` is still needed due to xxhash.c used by mysqlgcs
    keep = %w[boost duktape libbacktrace libcno lz4 rapidjson unordered_dense xxhash]
    (buildpath/"extra").each_child { |dir| rm_r(dir) unless keep.include?(dir.basename.to_s) }

    if OS.linux?
      # Disable ABI checking
      inreplace "cmake/abi_check.cmake", "RUN_ABI_CHECK 1", "RUN_ABI_CHECK 0"
    elsif MacOS.version <= :ventura
      ENV.append "LDFLAGS", "-L#{formula_opt_lib("llvm")}/unwind -lunwind"
      # When using Homebrew's superenv shims, we need to use HOMEBREW_LIBRARY_PATHS
      # rather than LDFLAGS for libc++ in order to correctly link to LLVM's libc++.
      ENV.prepend_path "HOMEBREW_LIBRARY_PATHS", formula_opt_lib("llvm")/"c++"
    end

    # -DINSTALL_* are relative to `CMAKE_INSTALL_PREFIX` (`prefix`)
    # -DWITH_FIDO=system isn't set as WebAuthn is disabled and bundled copy was removed.
    # Formula paths are set to avoid HOMEBREW_HOME logic in CMake scripts
    args = %W[
      -DCOMPILATION_COMMENT=Homebrew
      -DINSTALL_DOCDIR=share/doc/#{name}
      -DINSTALL_INCLUDEDIR=include/mysql
      -DINSTALL_INFODIR=share/info
      -DINSTALL_MANDIR=share/man
      -DINSTALL_MYSQLSHAREDIR=share/mysql
      -DINSTALL_PLUGINDIR=lib/plugin
      -DMYSQL_DATADIR=#{datadir}
      -DSYSCONFDIR=#{etc}
      -DBISON_EXECUTABLE=#{formula_opt_bin("bison")}/bison
      -DOPENSSL_ROOT_DIR=#{formula_opt_prefix(openssl)}
      -DWITH_ICU=#{formula_opt_prefix(icu4c)}
      -DWITH_AUTHENTICATION_WEBAUTHN=OFF
      -DWITH_SYSTEM_LIBS=ON
      -DWITH_EDITLINE=system
      -DWITH_LZ4=system
      -DWITH_PROTOBUF=system
      -DWITH_SSL=system
      -DWITH_ZLIB=system
      -DWITH_ZSTD=system
      -DWITH_UNIT_TESTS=OFF
      -DWITH_MYSQL_SERVER_TELEMETRY=OFF
      -DWITH_MYSQL_CLIENT_TELEMETRY=OFF
    ]

    if OS.linux?
      args << "-DCURL_LIBRARY=#{formula_opt_lib("curl")}"
      args << "-DCURL_INCLUDE_DIR=#{formula_opt_include("curl")}"
    end

    if OS.ohos?
      # OHOS dependencies such as ICU, protobuf and abseil are ELF DSOs whose
      # DT_NEEDED entries request libc++_shared.so. Build a private runtime from
      # the `llvm` formula used for this build so the executable and every DSO use
      # the same libc++ version instead of also loading the host's older runtime.
      libcxx_static = formula_opt_prefix("llvm")/"lib/aarch64-linux-ohos"
      libcxx_runtime = lib/"mysql"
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
      args << "-DCMAKE_EXE_LINKER_FLAGS=-L#{libcxx_runtime} -Wl,-rpath,#{libcxx_runtime}"
      args << "-DCMAKE_SHARED_LINKER_FLAGS=-L#{libcxx_runtime} -Wl,-rpath,#{libcxx_runtime}"
      args << "-DCMAKE_MODULE_LINKER_FLAGS=-L#{libcxx_runtime} -Wl,-rpath,#{libcxx_runtime}"

      # Enable the OHOS-specific CMake branches used by the local patches.
      args << "-DHARMONYBREW_OHOS=ON"

      # hmdfs does not support Unix domain socket files. Compile both MySQL and
      # X Plugin defaults into /data/storage/el2/base/files, which is on hmfs.
      args << "-DMYSQL_UNIX_ADDR=/data/storage/el2/base/files/mysql.sock"
      args << "-DMYSQLX_UNIX_ADDR=/data/storage/el2/base/files/mysqlx.sock"

      # rpcsvc-proto is keg-only, so pass the generator path instead of relying
      # on FIND_PROGRAM to discover it through PATH.
      args << "-DRPCGEN_EXECUTABLE=#{formula_opt_bin("rpcsvc-proto")}/rpcgen"
    end

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    # mysqld logs this under the cgroup memory limits of Homebrew CI, failing the check below
    inreplace prefix/"mysql-test/include/mtr_warnings.sql", '("THE_LAST_SUPPRESSION");',
              "(\"Server ignores the discovered container restrictions\"),\n (\"THE_LAST_SUPPRESSION\");"

    cd prefix/"mysql-test" do
      system "./mysql-test-run.pl", "check", "--vardir=#{buildpath}/mysql-test-vardir"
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
    # Make sure the var/mysql directory exists
    # Don't initialize database, it clashes when testing other MySQL-like implementations.
    init_data_dir "mysql", using: :mysql, base: :var
  end

  def caveats
    if OS.ohos?
      <<~EOS
        A "/etc/my.cnf" or "/etc/mysql/my.cnf" from another install may interfere
        with a Homebrew-built server starting up correctly.

        OpenHarmony does not provide `brew services`. To start MySQL manually run:
            #{opt_bin}/mysqld --daemonize --basedir=#{opt_prefix} --datadir=#{var}/mysql

        Do not pass `--user`: the server runs as the current OHOS sandbox user
        (the process UID), and the database `root` account is separate from it.

        We've installed your MySQL database without a root password. To secure it run:
            mysql_secure_installation

        MySQL is configured to only allow connections from localhost by default

        To connect run:
            mysql -u root
      EOS
    else
      <<~EOS
        A "/etc/my.cnf" or "/etc/mysql/my.cnf" from another install may interfere
        with a Homebrew-built server starting up correctly.

        Upgrading from MySQL <8.4 to MySQL >9.0 requires running MySQL 8.4 first:
         - brew services stop mysql
         - brew install mysql@8.4
         - brew services start mysql@8.4
         - brew services stop mysql@8.4
         - brew services start mysql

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
