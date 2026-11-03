class Mailutils < Formula
  desc "Swiss Army knife of email handling"
  homepage "https://mailutils.org/"
  url "https://ftpmirror.gnu.org/mailutils/mailutils-3.21.tar.gz"
  mirror "https://ftp.gnu.org/gnu/mailutils/mailutils-3.21.tar.gz"
  sha256 "5e305de7fcf2f744c8b210f1cfe904d49842bfc6d13a913031ec4dbf0c669c54"
  license "GPL-3.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "033921ecb6871c12980c67f806ebac30742d365d7dffd7361f95028279fef63a"
  end

  if OS.ohos?
    # OHOS's musl libc does not provide getpass(3), so use mailutils' own
    # stream-based password reader in popauth.
    patch do
      file "Patches/mailutils/0001-ohos-use-mu-getpass.patch"
    end
  end

  depends_on "gdbm"
  # OHOS uses musl, which does not provide libintl; upstream only depends on gettext on macOS.
  depends_on "gettext" if OS.ohos?
  depends_on "gnutls"
  depends_on "gsasl"
  depends_on "libtool"
  depends_on "libunistring"
  depends_on "readline"

  uses_from_macos "libxcrypt"

  on_macos do
    depends_on "gettext"
  end

  def install
    # This is hardcoded to be owned by `root`, but we have no privileges on installation.
    inreplace buildpath.glob("dotlock/Makefile.*") do |s|
      s.gsub! "chown root:mail", "true"
      s.gsub! "chmod 2755", "chmod 755"
    end

    if OS.ohos?
      # OHOS libc lacks getspnam(3) and getutxent(); disable shadow/utmpx autodetection.
      system "./configure", "--disable-mh",
                            "--disable-python",
                            "--disable-silent-rules",
                            "--without-fribidi",
                            "--without-guile",
                            "--without-tokyocabinet",
                            "ac_cv_header_shadow_h=no",
                            "ac_cv_header_utmpx_h=no",
                            *std_configure_args
    else
      system "./configure", "--disable-mh",
                            "--disable-python",
                            "--disable-silent-rules",
                            "--without-fribidi",
                            "--without-guile",
                            "--without-tokyocabinet",
                            *std_configure_args
    end
    system "make", "install"
  end

  test do
    system bin/"movemail", "--version"
  end
end
