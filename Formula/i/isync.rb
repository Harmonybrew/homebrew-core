class Isync < Formula
  desc "Synchronize a maildir with an IMAP server"
  homepage "https://isync.sourceforge.io/"
  url "https://downloads.sourceforge.net/project/isync/isync/1.5.1/isync-1.5.1.tar.gz"
  sha256 "28cc90288036aa5b6f5307bfc7178a397799003b96f7fd6e4bd2478265bb22fa"
  license "GPL-2.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "62ca6c64e537fa0a991383e27d2ae3e1f70b2a77285d16214137a498f780a7f8"
  end

  head do
    url "https://git.code.sf.net/p/isync/isync.git", branch: "master"
    depends_on "autoconf" => :build
    depends_on "automake" => :build
  end

  depends_on "berkeley-db@5"
  depends_on "openssl@4"

  uses_from_macos "cyrus-sasl"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  # OHOS: OpenHarmony's musl libc does not provide getpass(3), so add a
  # small terminal-based implementation for the password prompt.
  if OS.ohos?
    patch do
      file "Patches/isync/0001-ohos-getpass.patch"
    end
  end

  # Backport fix for OpenSSL 4
  # https://sourceforge.net/p/isync/isync/ci/bdd9ff8d931236e1926a58cb44bd2644e4538217/
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/387bb81ddd33238404a43182d6daf36de73247e9/Patches/isync/openssl-4.diff"

    sha256 "6409f5b0907ba7deed05c4520299c6864f048cd0c9a9a6f3d10c0da3dda160bd"
    type :backport
  end

  deny_network_access!

  def install
    system "./autogen.sh" if build.head?
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  unless OS.ohos?
    service do
      run [opt_bin/"mbsync", "-a"]
      run_type :interval
      interval 300
      keep_alive false
      environment_variables PATH: std_service_path_env
      log_path File::NULL
      error_log_path File::NULL
    end
  end

  test do
    system bin/"mbsync-get-cert", "duckduckgo.com:443"
  end
end
