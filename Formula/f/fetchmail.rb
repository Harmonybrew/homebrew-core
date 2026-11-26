class Fetchmail < Formula
  desc "Client for fetching mail from POP, IMAP, ETRN or ODMR-capable servers"
  homepage "https://www.fetchmail.info/"
  url "https://downloads.sourceforge.net/project/fetchmail/branch_6.6/fetchmail-6.6.10.tar.xz"
  sha256 "f32f1ecfdb99a243b6f7fef5d1b5f5aeac2bb0a45ce0162552d6063db3b48073"
  license all_of: [
    "LGPL-2.1-or-later",
    "ISC",
    "BSD-3-Clause",
    :public_domain,
    "GPL-2.0-or-later" => { with: "openvpn-openssl-exception" },
  ]

  livecheck do
    url :stable
    regex(%r{url=.*?/branch_\d+(?:\.\d+)*?/fetchmail[._-]v?(\d+(?:\.\d+)+)\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "31f334ebb39c2c28cdf4d6417e1c63edaaca09c90c80084ad6c4a8de1bcc6325"
  end

  depends_on "pkgconf" => :build
  depends_on "openssl@4"

  deny_network_access!

  if OS.ohos?
    # HarmonyOS: getpwuid() returns NULL because users are not listed in
    # /etc/passwd, so fall back to the USER/LOGNAME and HOME environment.
    patch do
      file "Patches/fetchmail/0001-add-getenv-home-fallback.patch"
    end
  end

  def install
    system "./configure", "--with-ssl=#{formula_opt_prefix("openssl@4")}",
                          *std_configure_args
    system "make", "install"
  end

  test do
    system bin/"fetchmail", "--version"
  end
end
