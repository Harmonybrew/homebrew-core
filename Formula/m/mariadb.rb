class Mariadb < Formula
  desc "Drop-in replacement for MySQL"
  homepage "https://mariadb.org/"
  url "https://archive.mariadb.org/mariadb-13.1.2/source/mariadb-13.1.2.tar.gz"
  sha256 "097bf3b7692ebbe8106a854af4ada1f4ecb0759c93ebd946b536fe9ef78eaa7a"
  license "GPL-2.0-only"

  livecheck do
    url "https://downloads.mariadb.org/rest-api/mariadb/all-releases/?olderReleases=false"
    strategy :json do |json|
      json["releases"]&.map do |release|
        next if release["status"] != "stable"

        release["release_number"]
      end
    end
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "02c05c320b45552547358544bcf89c628cb4e3f924f3aa323d452f01aa770a85"
  end

  depends_on "bison" => :build
  depends_on "cmake" => :build
  depends_on "fmt" => :build
  depends_on "pkgconf" => :build
  depends_on "groonga"
  depends_on "lz4"
  depends_on "lzo"
  depends_on "openssl@4"
  depends_on "pcre2"
  depends_on "xz"
  depends_on "zstd"

  uses_from_macos "bzip2"
  uses_from_macos "krb5"
  uses_from_macos "libedit"
  uses_from_macos "libxcrypt"
  uses_from_macos "libxml2"
  uses_from_macos "ncurses"

  on_macos do
    depends_on "openjdk" => :build
  end

  on_linux do
    depends_on "linux-pam"
    depends_on "zlib-ng-compat"
  end

  conflicts_with "mysql", "percona-server", because: "mariadb, mysql, and percona install the same binaries"

  # Apply open PR to fix issue when using OpenSSL 4. This has been applied by
  # Debian Forky / Ubuntu Stonking since Aug/Sep 2026. MariaDB may end up merging
  # https://github.com/MariaDB/server/pull/5652 instead but it doesn't cleanly apply.
  patch do
    url "https://github.com/MariaDB/server/commit/5ca4ab639ad5f99d74f794b54ba1b4d6182ec2a9.patch?full_index=1"
    sha256 "a0cc83631f63368457f8880626a18bb791409dfe02a672989b94b205c2cefaef"
    type :unofficial
    resolves "https://github.com/MariaDB/server/pull/5029"
  end

  # OHOS-specific patches.
  if OS.ohos?
    # wsrep's gtid.hpp needs <sys/types.h>, which the OHOS headers do not
    # include transitively.
    patch do
      file "Patches/mariadb/0001-wsrep-gtid-include-sys-types.patch"
    end

    patch do
      # The OHOS clang toolchain compiles without unwind tables, so the
      # .cfi_escape directives in the DuckDB/libmariadb fiber context asm
      # land outside any .cfi_startproc frame and fail to assemble.
      file "Patches/mariadb/0002-fix-fiber-context-cfi-on-ohos.patch"
    end

    patch do
      # The DuckDB engine links -latomic for 16-byte atomics, but aarch64
      # lowers them to native instructions and the OHOS toolchain ships no
      # libatomic, so only link it on non-aarch64.
      file "Patches/mariadb/0003-duckdb-skip-libatomic-on-aarch64.patch"
    end

    patch do
      # hmdfs does not implement fallocate() and reports EACCES, which InnoDB
      # treats as fatal instead of falling back to zero-filling the file.
      file "Patches/mariadb/0004-innodb-fallocate-eacces-fallback.patch"
    end

    patch do
      # The OHOS fcntl.h exposes FALLOC_FL_PUNCH_HOLE and
      # FALLOC_FL_KEEP_SIZE but not FALLOC_FL_ZERO_RANGE.
      file "Patches/mariadb/0005-innodb-fallocate-zero-range-on-ohos.patch"
    end
  end

  allow_network_access! :test

  def install
    ENV.runtime_cpu_detection

    # Set basedir and ldata so that mysql_install_db can find the server
    # without needing an explicit path to be set. This can still
    # be overridden by calling --basedir= when calling.
    inreplace "scripts/mysql_install_db.sh" do |s|
      s.change_make_var! "basedir", "\"#{prefix}\""
      s.change_make_var! "ldata", "\"#{var}/mysql\""

      if OS.ohos?
        # The script chowns the data directory when --user is non-empty, but
        # the OHOS sandbox has no chown. Clear the parsed user so it runs as
        # the current user and does not pass --user to the bootstrap server.
        s.gsub!(%q{--user=*) user=`parse_arg "$arg"` ;;}, %q{--user=*) user="" ;;})

        # The sandbox UID cannot be resolved through the passwd database, so
        # socket authentication cannot name a valid user. Use a passwordless
        # root account instead.
        s.gsub!(/^auth_root_authentication_method=socket$/, "auth_root_authentication_method=normal")
      end
    end

    # Use brew groonga
    rm_r "storage/mroonga/vendor/groonga"
    rm_r "extra/wolfssl"
    rm_r "zlib"

    # -DINSTALL_* are relative to prefix
    args = %W[
      -DMYSQL_DATADIR=#{var}/mysql
      -DINSTALL_INCLUDEDIR=include/mysql
      -DINSTALL_MANDIR=share/man
      -DINSTALL_DOCDIR=share/doc/#{name}
      -DINSTALL_INFODIR=share/info
      -DINSTALL_MYSQLSHAREDIR=share/mysql
      -DWITH_LIBFMT=system
      -DWITH_PCRE=system
      -DWITH_SSL=system
      -DWITH_ZLIB=system
      -DWITH_UNIT_TESTS=OFF
      -DDEFAULT_CHARSET=utf8mb4
      -DDEFAULT_COLLATION=utf8mb4_general_ci
      -DINSTALL_SYSCONFDIR=#{etc}
      -DCOMPILATION_COMMENT=#{tap.user}
    ]

    if OS.linux?
      args << "-DWITH_NUMA=OFF"
      args << "-DENABLE_DTRACE=NO"
      args << "-DCONNECT_WITH_JDBC=OFF"
      # OHOS: the example daemon plugin is not built.
      args << "-DPLUGIN_DAEMON_EXAMPLE=NO" if OS.ohos?
    end

    if OS.ohos?
      # hmdfs does not support Unix domain socket files. Compile the default
      # socket path into the server and clients on hmfs, which does.
      args << "-DMYSQL_UNIX_ADDR=/data/storage/el2/base/files/mariadb.sock"
    end

    system "cmake", "-S", ".", "-B", "_build", *std_cmake_args, *args
    system "cmake", "--build", "_build"
    system "cmake", "--install", "_build"

    # Fix my.cnf to point to #{etc} instead of /etc
    (etc/"my.cnf.d").mkpath
    inreplace "#{etc}/my.cnf", "!includedir /etc/my.cnf.d",
                               "!includedir #{etc}/my.cnf.d"
    touch etc/"my.cnf.d/.homebrew_dont_prune_me"

    # Save space
    rm_r(prefix/"mariadb-test")
    rm_r(prefix/"sql-bench")

    # Link the setup scripts into bin
    bin.install_symlink [
      prefix/"scripts/mariadb-install-db",
      prefix/"scripts/mysql_install_db",
    ]

    # Fix up the control script and link into bin
    inreplace "#{prefix}/support-files/mysql.server", /^(PATH=".*)(")/, "\\1:#{HOMEBREW_PREFIX}/bin\\2"

    bin.install_symlink prefix/"support-files/mysql.server"

    # Fix user variable used by su_kill - Credit: https://stackoverflow.com/questions/59936589
    inreplace "#{prefix}/support-files/mysql.server", /^user='mysql'/, "user=$(whoami)"

    # Move sourced non-executable out of bin into libexec
    libexec.install "#{bin}/wsrep_sst_common"
    # Fix up references to wsrep_sst_common
    %w[
      wsrep_sst_mysqldump
      wsrep_sst_rsync
      wsrep_sst_mariabackup
    ].each do |f|
      inreplace "#{bin}/#{f}", "$(dirname \"$0\")/wsrep_sst_common",
                               "#{libexec}/wsrep_sst_common"
    end

    # Install my.cnf that binds to 127.0.0.1 by default
    (buildpath/"my.cnf").write <<~EOS
      # Default Homebrew MySQL server config
      [mysqld]
      # Only allow connections from localhost
      bind-address = 127.0.0.1
    EOS
    etc.install "my.cnf"
  end

  post_install_steps do
    # Make sure the var/mysql directory exists
    # Don't initialize database, it clashes when testing other MySQL-like implementations.
    init_data_dir "mysql", using: :mariadb, base: :var
  end

  def caveats
    if OS.ohos?
      <<~EOS
        A "/etc/my.cnf" from another install may interfere with a Homebrew-built
        server starting up correctly.

        OpenHarmony does not provide `brew services`. To start MariaDB manually run:
            #{opt_bin}/mariadbd-safe --datadir=#{var}/mysql

        Do not pass `--user`: the server runs as the current OHOS sandbox user.

        The default Unix socket is /data/storage/el2/base/files/mariadb.sock.

        MariaDB is configured to only allow connections from localhost by default
      EOS
    else
      <<~EOS
        A "/etc/my.cnf" from another install may interfere with a Homebrew-built
        server starting up correctly.

        MySQL is configured to only allow connections from localhost by default
      EOS
    end
  end

  service do
    run [opt_bin/"mariadbd-safe", "--datadir=#{var}/mysql"]
    keep_alive true
    working_dir var
  end

  test do
    (testpath/"mysql").mkpath
    (testpath/"tmp").mkpath

    if OS.ohos?
      # mysql_install_db chowns the data directory when --user is given, and
      # the OpenHarmony sandbox has no chown. Let the server run as the
      # current user.
      system bin/"mysql_install_db", "--no-defaults",
        "--basedir=#{prefix}", "--datadir=#{testpath}/mysql", "--tmpdir=#{testpath}/tmp",
        "--auth-root-authentication-method=normal"

      port = free_port
      socket =
        if File.directory?("/data/storage/el2/base/files")
          Pathname.new("/data/storage/el2/base/files")/"mariadb-test-#{Process.pid}.sock"
        else
          testpath/"mysql.sock"
        end
      mysqld_args = %W[
        --no-defaults
        --basedir=#{prefix}
        --port=#{port}
        --socket=#{socket}
        --datadir=#{testpath}/mysql
        --tmpdir=#{testpath}/tmp
      ]
      # mariadbd refuses to run as root unless --user explicitly allows it.
      # On a device the test runs as the sandbox user, where it must be omitted.
      mysqld_args << "--user=root" if Process.uid.zero?
      client_args = %W[
        --socket=#{socket}
        --port=#{port}
        --user=root
        --password=
      ]

      pid = spawn(bin/"mysqld", *mysqld_args)
      begin
        sleep 5
        output = shell_output("#{bin}/mysql #{client_args.join(" ")} --execute='show databases;'")
        assert_match "information_schema", output
      ensure
        system bin/"mysqladmin", *client_args, "shutdown"
        Process.kill "TERM", pid
        socket.unlink if socket.exist?
      end
    else
      system bin/"mysql_install_db", "--no-defaults", "--user=#{ENV["USER"]}",
        "--basedir=#{prefix}", "--datadir=#{testpath}/mysql", "--tmpdir=#{testpath}/tmp",
        "--auth-root-authentication-method=normal"
      port = free_port
      fork do
        system bin/"mysqld", "--no-defaults", "--user=#{ENV["USER"]}",
          "--datadir=#{testpath}/mysql", "--port=#{port}", "--tmpdir=#{testpath}/tmp"
      end
      sleep 5
      assert_match "information_schema",
        shell_output("#{bin}/mysql --port=#{port} --user=root --password= --execute='show databases;'")
      system bin/"mysqladmin", "--port=#{port}", "--user=root", "--password=", "shutdown"
    end
  end
end
