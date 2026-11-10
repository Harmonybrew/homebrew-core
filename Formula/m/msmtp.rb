class Msmtp < Formula
  desc "SMTP client that can be used as an SMTP plugin for Mutt"
  homepage "https://marlam.de/msmtp/"
  url "https://marlam.de/msmtp/releases/msmtp-1.8.34.tar.xz"
  sha256 "84e8fe2a5a80a1ee7802013b3fbdb846a3f27a4163cf37a1c6d7c7f888873ead"
  license "GPL-3.0-or-later"
  revision 1

  livecheck do
    url "https://marlam.de/msmtp/download/"
    regex(/href=.*?msmtp[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "bd1281e058ece8e1b7525142c4d422101c044498feb2a32db1d016c0e6f249b7"
  end

  depends_on "pkgconf" => :build
  depends_on "gnutls"
  depends_on "libidn2"
  # muslext supplies getpass(3), which musl libc does not export.
  depends_on "muslext" if OS.ohos?

  on_macos do
    depends_on "gettext"
  end

  deny_network_access!

  def install
    if OS.ohos?
      ENV.append "CFLAGS", "-include muslext/getpass.h"
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      ENV.append "LIBS", "-lmuslext"
    end

    # gnulib's base64.h uses `bool` without including
    # <stdbool.h>, assuming C23. Force the include for pre-C23 compilers.
    ENV.append_to_cflags "-include stdbool.h"

    system "./configure", "--disable-silent-rules", "--with-macosx-keyring", *std_configure_args
    system "make", "install"
    (pkgshare/"scripts").install "scripts/msmtpq"
  end

  test do
    system bin/"msmtp", "--help"
  end
end
