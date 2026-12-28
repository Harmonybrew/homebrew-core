class Coreutils < Formula
  desc "GNU File, Shell, and Text utilities"
  homepage "https://www.gnu.org/software/coreutils/"
  url "https://ftpmirror.gnu.org/coreutils/coreutils-9.13.tar.xz"
  mirror "https://ftp.gnu.org/gnu/coreutils/coreutils-9.13.tar.xz"
  sha256 "10eecd69e248a3c78c8103acbedb28eaa40e8d411f0f2bc779ba1c016daa78f9"
  license "GPL-3.0-or-later"
  compatibility_version 1

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c5d0662b80468e59ddf4bcf072b7e7527b30ffe74f860980b13abe5a1186a6a9"
  end

  head do
    url "https://git.savannah.gnu.org/git/coreutils.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "bison" => :build
    depends_on "gettext" => :build
    depends_on "wget" => :build
    depends_on "xz" => :build
  end

  depends_on "texinfo" => :build
  depends_on "gmp"
  uses_from_macos "gperf" => :build

  on_macos do
    depends_on "openssl@4"
  end

  on_sonoma :or_older do
    conflicts_with "md5sha1sum", because: "both install `md5sum` and `sha1sum` binaries"
  end

  on_linux do
    depends_on "acl"
    depends_on "attr"
  end

  conflicts_with "b2sum", because: "both install `b2sum` binaries"
  conflicts_with "gfold", because: "both install `gfold` binaries"
  conflicts_with "idutils", because: "both install `gid` and `gid.1`"

  if OS.ohos?
    # OHOS: gnulib's `freadahead` has no branch for the OHOS C library.
    patch do
      file "Patches/coreutils/0001-port-gnulib-to-ohos.patch"
    end
    # OHOS: hole punching is rejected with EPERM/EACCES rather than ENOTSUP.
    patch do
      file "Patches/coreutils/0002-cp-ignore-hole-punch-eperm-eacces.patch"
    end
    # OHOS: musl's getpwuid reads /etc/passwd only and cannot resolve
    # application-sandbox UIDs, so `whoami` always fails. Fall back to the
    # system account adapter (libaccount_posix_adapter.z.so), the same
    # approach the system toybox uses.
    patch do
      file "Patches/coreutils/0003-ohos-whoami-account-adapter.patch"
    end
  end

  # https://github.com/Homebrew/homebrew-core/pull/36494
  def breaks_macos_users
    %w[dir dircolors vdir]
  end

  deny_network_access!

  def install
    ENV.runtime_cpu_detection
    system "./bootstrap" if build.head?

    args = %w[
      --program-prefix=g
      --with-libgmp
      --without-selinux
    ]
    # OHOS: keeps `vmsplice` disabled, which via `src/splice.h` also disables
    # the `splice` fast path that `cat` and `yes` share.
    args << "ac_cv_func_vmsplice=no" if OS.ohos?
    # OHOS builds run configure as root, which GNU configure refuses unless
    # overridden. Upstream builds as an unprivileged user.
    args << "FORCE_UNSAFE_CONFIGURE=1" if OS.ohos?

    if OS.mac?
      openssl = dep("openssl")
      ENV.append "CPPFLAGS", "-I#{openssl.opt_include}"
      ENV.append "LDFLAGS", "-L#{openssl.opt_lib}"
    end

    system "./configure", *args, *std_configure_args
    system "make", "install"

    no_conflict = if OS.mac?
      []
    elsif OS.ohos?
      # OHOS: installs every command without the "g" prefix.
      coreutils_filenames(bin)
    else
      %w[
        b2sum base32 basenc chcon dir dircolors factor hostid md5sum nproc numfmt pinky ptx realpath runcon
        sha1sum sha224sum sha256sum sha384sum sha512sum shred shuf stdbuf tac timeout truncate vdir
      ]
    end

    # Symlink all commands into libexec/gnubin without the 'g' prefix
    coreutils_filenames(bin).each do |cmd|
      (libexec/"gnubin").install_symlink bin/"g#{cmd}" => cmd

      # Find non-conflicting commands on macOS
      which_cmd = which(cmd)
      no_conflict << cmd if OS.mac? && (which_cmd.nil? || !which_cmd.to_s.start_with?(%r{(/usr)?/s?bin}))
    end
    # Symlink all man(1) pages into libexec/gnuman without the 'g' prefix
    coreutils_filenames(man1).each do |cmd|
      (libexec/"gnuman/man1").install_symlink man1/"g#{cmd}" => cmd
    end
    (libexec/"gnubin").install_symlink "../gnuman" => "man"

    no_conflict -= breaks_macos_users if OS.mac?
    # Symlink non-conflicting binaries
    no_conflict.each do |cmd|
      bin.install_symlink "g#{cmd}" => cmd
      man1.install_symlink "g#{cmd}.1" => "#{cmd}.1"
    end
  end

  def caveats
    # OHOS: installs every command both with and without the "g" prefix, so the
    # upstream "add gnubin to your PATH" hint does not apply.
    return if OS.ohos?

    msg = "Commands also provided by macOS and the commands #{breaks_macos_users.join(", ")}"
    on_linux do
      msg = "All commands"
    end
    <<~EOS
      #{msg} have been installed with the prefix "g".
      If you need to use these commands with their normal names, you can add a "gnubin" directory to your PATH with:
        PATH="#{opt_libexec}/gnubin:$PATH"
    EOS
  end

  def coreutils_filenames(dir)
    filenames = []
    dir.find do |path|
      next if path.directory? || path.basename.to_s == ".DS_Store"

      filenames << path.basename.to_s.sub(/^g/, "")
    end
    filenames.sort
  end

  test do
    (testpath/"test").write("test")
    (testpath/"test.sha1").write("a94a8fe5ccb19ba61c4c0873d391e987982fbbd3 test")
    system bin/"gsha1sum", "-c", "test.sha1"
    system bin/"gln", "-f", "test", "test.sha1"
  end
end
