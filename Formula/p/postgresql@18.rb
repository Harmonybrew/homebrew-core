class PostgresqlAT18 < Formula
  desc "Object-relational database system"
  homepage "https://www.postgresql.org/"
  url "https://ftp.postgresql.org/pub/source/v18.6/postgresql-18.6.tar.bz2"
  sha256 "555610c24d53e4316da5b7d3fc25c279d96856d5e0e23ee308c328c5fa881d9f"
  license "PostgreSQL"
  revision 1

  livecheck do
    url "https://ftp.postgresql.org/pub/source/"
    regex(%r{href=["']?v?(18(?:\.\d+)+)/?["' >]}i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "474995f6fa33e8604592a666b10715933570f9fc9425a77f39edb1e7d406091f"
  end

  keg_only :versioned_formula

  # https://www.postgresql.org/support/versioning/
  deprecate! date: "2030-11-14", because: :unsupported
  disable! date: "2031-11-14", because: :unsupported

  depends_on "docbook" => :build
  depends_on "docbook-xsl" => :build
  depends_on "gettext" => :build
  depends_on "pkgconf" => :build
  depends_on "icu4c@78"
  # GSSAPI provided by Kerberos.framework crashes when forked.
  # See https://github.com/Homebrew/homebrew-core/issues/47494.
  depends_on "krb5"
  depends_on "lz4"
  depends_on "openssl@4"
  depends_on "readline"
  depends_on "zstd"

  uses_from_macos "bison" => :build
  uses_from_macos "flex" => :build
  uses_from_macos "curl"
  uses_from_macos "libxml2"
  uses_from_macos "libxslt"
  uses_from_macos "openldap"
  uses_from_macos "perl"

  on_macos do
    depends_on "gettext"
  end

  on_linux do
    depends_on "linux-pam"
    depends_on "util-linux"
    depends_on "zlib-ng-compat"
  end

  # OpenHarmony adaptations:
  # — fallback to PGUSER/USER/LOGNAME env vars when getpwuid fails (UID not in /etc/passwd)
  #      covers: src/interfaces/libpq/fe-auth.c (libpq) + src/common/username.c (initdb/psql/pg_ctl)
  # — default directory/file modes permit group access (filesystem UID remapping)
  # — default unix_socket_directories to /data/storage/el2/base/haps/entry/files (/tmp is read-only)
  # — skip data dir permission/ownership checks (UID/permissions not portable)
  # — hardcode initdb defaults (UTF-8) + force mmap DSM (initdb matches backend)
  # — skip SysV shmget for main shared memory (OpenHarmony seccomp blocks shmget)
  # — force DSM implementation to mmap (avoid shm_open)
  if OS.ohos?
    patch do
      file "Patches/postgresql@18/fe-auth-username-fallback.patch"
    end
    patch do
      file "Patches/postgresql@18/file-perm-group-default.patch"
    end
    patch do
      file "Patches/postgresql@18/pg-config-no-unix-socket.patch"
    end
    patch do
      file "Patches/postgresql@18/miscinit-relaxed-perm-check.patch"
    end
    patch do
      file "Patches/postgresql@18/initdb-hardcode-defaults.patch"
    end
    patch do
      file "Patches/postgresql@18/skip-sysv-shmem.patch"
    end
    patch do
      file "Patches/postgresql@18/dsm-mmap-default.patch"
    end
  end

  def install
    # Modify Makefile to link macOS binaries using Cellar path. Otherwise, binaries are linked
    # using #{HOMEBREW_PREFIX}/lib path set during ./configure, which will cause audit failures
    # for broken linkage as the paths are not created until post-install step.
    inreplace "src/Makefile.shlib", "-install_name '$(libdir)/", "-install_name '#{lib}/postgresql/"

    ENV["XML_CATALOG_FILES"] = etc/"xml/catalog"
    ENV.runtime_cpu_detection
    ENV.delete "PKG_CONFIG_LIBDIR"
    ENV.prepend "LDFLAGS", "-L#{formula_opt_lib("openssl@4")} -L#{formula_opt_lib("readline")}"
    ENV.prepend "CPPFLAGS", "-I#{formula_opt_include("openssl@4")} -I#{formula_opt_include("readline")}"

    # Fix 'libintl.h' file not found for extensions
    # Update config to fix `error: could not find function 'gss_store_cred_into' required for GSSAPI`
    if OS.mac?
      ENV.prepend "LDFLAGS", "-L#{formula_opt_lib("gettext")} -L#{formula_opt_lib("krb5")}"
      ENV.prepend "CPPFLAGS", "-I#{formula_opt_include("gettext")} -I#{formula_opt_include("krb5")}"
    end

    args = %W[
      --datadir=#{HOMEBREW_PREFIX}/share/#{name}
      --includedir=#{HOMEBREW_PREFIX}/include/#{name}
      --sysconfdir=#{etc}
      --docdir=#{doc}
      --enable-nls
      --enable-thread-safety
      --with-gssapi
      --with-icu
      --with-ldap
      --with-libxml
      --with-libxslt
      --with-lz4
      --with-zstd
      --with-openssl
      --with-libcurl
      --with-pam
      --with-perl
      --with-uuid=e2fs
    ]
    args << "--with-extra-version= (#{tap.user})" if tap
    args += %w[--with-bonjour --with-tcl] if OS.mac?

    # PostgreSQL by default uses xcodebuild internally to determine this,
    # which does not work on CLT-only installs.
    args << "PG_SYSROOT=#{MacOS.sdk_path}" if OS.mac?

    system "./configure", *args, *std_configure_args(libdir: HOMEBREW_PREFIX/"lib/#{name}")
    system "make"
    # We use an unversioned `postgresql` subdirectory rather than `#{name}` so that the
    # post-installed symlinks can use non-conflicting `#{name}` and be retained on `brew unlink`.
    # Removing symlinks may break PostgreSQL as its binaries expect paths from ./configure step.
    system "make", "install-world", "datadir=#{share}/postgresql",
                                    "libdir=#{lib}/postgresql",
                                    "includedir=#{include}/postgresql"

    # Modify the Makefile back so dependents pick up common path
    makefile = lib/"postgresql/pgxs/src/Makefile.shlib"
    inreplace makefile, "-install_name '#{lib}/postgresql/", "-install_name '$(libdir)/"
  end

  post_install_steps do
    mkdir_p "log", base: :var
    # Manually link files from keg to non-conflicting versioned directories in HOMEBREW_PREFIX.
    # Retain existing real directories for extensions if directory structure matches
    symlink_tree "include/postgresql", "include/{{formula_name}}"
    symlink_tree "lib/postgresql", "lib/{{formula_name}}"
    symlink_tree "share/postgresql", "share/{{formula_name}}"
    # Also link versioned executables
    symlink_children "bin", suffix: "-{{version.major}}"
    if OS.ohos?
      # OpenHarmony: initdb needs an explicit PGUSER (the sandbox UID is not in /etc/passwd),
      # so only create the data directory here and leave initialisation to the user (see caveats).
      mkdir_p formula_name, base: :var
    else
      # Don't initialize database, it clashes when testing other PostgreSQL versions.
      init_data_dir formula_name, using: :postgresql, base: :var
    end
  end

  def postgresql_datadir
    var/name
  end

  def postgresql_log_path
    var/"log/#{name}.log"
  end

  def caveats
    if OS.ohos?
      <<~EOS
        OpenHarmony: only an (uninitialised) data directory is created, and there is no
        `brew services` there. Initialise the cluster and run the server yourself -
        `initdb` and every client tool need an explicit PGUSER, because the sandbox
        UID is not in /etc/passwd:
          export PGUSER=currentUser
          initdb --locale=en_US.UTF-8 -E UTF-8 #{postgresql_datadir}
          pg_ctl -D #{postgresql_datadir} -l #{postgresql_log_path} start   # stop: ... stop

        When uninstalling, some dead symlinks are left behind so you may want to run:
          brew cleanup --prune-prefix
      EOS
    else
      <<~EOS
        This formula has created a default database cluster with:
          initdb --locale=en_US.UTF-8 -E UTF-8 #{postgresql_datadir}

        When uninstalling, some dead symlinks are left behind so you may want to run:
          brew cleanup --prune-prefix

        If the service fails to start with a "postmaster.pid" lock file error after
        an unclean shutdown, and no postgres is running, remove the stale file:
          rm #{postgresql_datadir}/postmaster.pid
      EOS
    end
  end

  # OpenHarmony does not provide `brew services`, so the upstream service block is kept off OHOS.
  unless OS.ohos?
    service do
      run [opt_bin/"postgres", "-D", f.postgresql_datadir]
      environment_variables LC_ALL: "en_US.UTF-8"
      # Not `true`: a stale `postmaster.pid` makes `postgres` exit 1, which would restart forever
      keep_alive crashed: true
      log_path f.postgresql_log_path
      error_log_path f.postgresql_log_path
      stop_timeout 120
      working_dir HOMEBREW_PREFIX
    end
  end

  test do
    # OpenHarmony: `initdb` needs an explicit PGUSER there (the sandbox UID is not in
    # /etc/passwd), so it is skipped there like it is on GitHub Actions.
    initdb_runs = !OS.ohos? && !ENV["HOMEBREW_GITHUB_ACTIONS"]
    system bin/"initdb", "--locale=en_US.UTF-8", "-E UTF-8", testpath/"test" if initdb_runs

    [bin/"pg_config", HOMEBREW_PREFIX/"bin/pg_config-#{version.major}"].each do |pg_config|
      assert_equal "#{HOMEBREW_PREFIX}/share/#{name}", shell_output("#{pg_config} --sharedir").chomp
      assert_equal "#{HOMEBREW_PREFIX}/lib/#{name}", shell_output("#{pg_config} --libdir").chomp
      assert_equal "#{HOMEBREW_PREFIX}/lib/#{name}", shell_output("#{pg_config} --pkglibdir").chomp
      assert_equal "#{HOMEBREW_PREFIX}/include/#{name}", shell_output("#{pg_config} --pkgincludedir").chomp
      assert_equal "#{HOMEBREW_PREFIX}/include/#{name}/server", shell_output("#{pg_config} --includedir-server").chomp
      assert_match "-I#{formula_opt_include("gettext")}", shell_output("#{pg_config} --cppflags") if OS.mac?
    end
    assert_path_exists lib/"postgresql/#{shared_library("libpq-oauth-18")}"
  end
end
