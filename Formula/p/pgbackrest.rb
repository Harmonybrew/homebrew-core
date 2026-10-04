class Pgbackrest < Formula
  desc "Reliable PostgreSQL Backup & Restore"
  homepage "https://pgbackrest.org"
  url "https://github.com/pgbackrest/pgbackrest/releases/download/release/2.59.2/pgbackrest-2.59.2.tar.gz"
  sha256 "dbdc5edb5161c57bd3ae61e416b1cd763205ad6ce41d9356114432a0cc0ce577"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a9a5e4f728dcbf5667a6a147f86b71b12030715e8d69d5c96a18737cef0a0179"
  end

  depends_on "cmake" => :build
  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "libpq"
  depends_on "libssh2"
  depends_on "lz4"
  depends_on "openssl@3"
  depends_on "zstd"

  uses_from_macos "bzip2"
  uses_from_macos "libxml2"

  on_linux do
    depends_on "zlib-ng-compat"
  end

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
