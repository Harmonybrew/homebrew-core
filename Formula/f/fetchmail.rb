class Fetchmail < Formula
  desc "Client for fetching mail from POP, IMAP, ETRN or ODMR-capable servers"
  homepage "https://www.fetchmail.info/"
  url "https://downloads.sourceforge.net/project/fetchmail/branch_6.6/fetchmail-6.6.8.tar.xz"
  sha256 "fff279d7ffbf4d9449110f715c0deb5ff5a2b13b317914b6f2c810ea12a0b7e1"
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
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0b3340f936fbe2fe226f519075a1afa824801855b0d07e33b07fe76ecb3124e0"
  end

  depends_on "pkgconf" => :build

  # Harmonybrew: OHOS builds keep openssl@3 to avoid changing the evaluated
  # dependencies/build behavior of the existing formula and bottle.
  depends_on "openssl@3" if OS.ohos?
  depends_on "openssl@4" unless OS.ohos?

  deny_network_access!

  if OS.ohos?
    # HarmonyOS: getpwuid() returns NULL because users are not listed in
    # /etc/passwd, so fall back to the USER/LOGNAME and HOME environment.
    patch do
      file "Patches/fetchmail/0001-add-getenv-home-fallback.patch"
    end
  end

  def install
    # Harmonybrew: OHOS keeps openssl@3; upstream uses openssl@4 elsewhere.
    openssl = OS.ohos? ? "openssl@3" : "openssl@4"
    system "./configure", "--with-ssl=#{formula_opt_prefix(openssl)}",
                          *std_configure_args
    system "make", "install"
  end

  test do
    system bin/"fetchmail", "--version"
  end
end
