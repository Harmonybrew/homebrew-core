class Pgbackrest < Formula
  desc "Reliable PostgreSQL Backup & Restore"
  homepage "https://pgbackrest.org"
  url "https://github.com/pgbackrest/pgbackrest/releases/download/release/2.60.1/pgbackrest-2.60.1.tar.gz"
  sha256 "c6d8190fee982f0febdd2ca5ca112f83b4b0905ef9949e9cf64a46a6cc138026"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "50dc20a2f9953a7f72a0bf5158bc4276fddb938cabd48f56363d1cc2c34e6ca0"
  end

  depends_on "cmake" => :build
  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "libpq"
  depends_on "libssh2"
  depends_on "lz4"
  depends_on "openssl@4"
  depends_on "zstd"

  uses_from_macos "bzip2"
  uses_from_macos "libxml2"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  deny_network_access!

  def install
    ENV.append "LDFLAGS", "-Wl,-rpath,#{rpath(target: formula_opt_lib("libpq"))}" if OS.linux?

    system "meson", "setup", "build", *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    if OS.ohos?
      # pgbackrest 2.59+ refuses to run the info command as root, which is the
      # case in the OHOS build environment (only the root user exists).
      args = Process.uid.zero? ? ["--allow-root"] : []
      output = shell_output("#{bin}/pgbackrest info #{args.join(" ")}")
    else
      output = shell_output("#{bin}/pgbackrest info")
    end
    assert_match "No stanzas exist in the repository.", output
  end
end
