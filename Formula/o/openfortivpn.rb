class Openfortivpn < Formula
  desc "Open Fortinet client for PPP+TLS VPN tunnel services"
  homepage "https://github.com/adrienverge/openfortivpn"
  url "https://github.com/adrienverge/openfortivpn/archive/refs/tags/v1.24.1.tar.gz"
  sha256 "c40d33acd97b89c2e943bfd839c19b69e5a7a5997052e2fc9a595602745c0465"
  license "GPL-3.0-or-later" => { with: "cryptsetup-OpenSSL-exception" }
  head "https://github.com/adrienverge/openfortivpn.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f9d0323b05fc0071bb29e09ebb16a74f980d6145b4c1655668917d64175de619"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "pkgconf" => :build
  depends_on "openssl@4"

  if OS.ohos?
    # OHOS is musl-based and does not provide pthread_cancel(3).  Drop the
    # configure requirement and skip the cancellation calls at shutdown;
    # the semaphore-driven shutdown path and thread joins remain unchanged.
    patch do
      file "Patches/openfortivpn/0001-configure-ac-remove-pthread-cancel-check.patch"
    end

    patch do
      file "Patches/openfortivpn/0002-io-c-guard-pthread-cancel-for-ohos.patch"
    end
  end

  # awaiting formula creation
  # uses_from_macos "pppd"

  def install
    system "./autogen.sh"
    system "./configure", "--disable-silent-rules",
                          "--enable-legacy-pppd", # only for pppd < 2.5.0
                          "--sysconfdir=#{etc}/openfortivpn",
                          *std_configure_args
    system "make", "install"
  end

  unless OS.ohos?
    service do
      run [opt_bin/"openfortivpn", "-c", etc/"openfortivpn/openfortivpn/config"]
      keep_alive true
      require_root true
      log_path var/"log/openfortivpn.log"
      error_log_path var/"log/openfortivpn.log"
    end
  end

  test do
    system bin/"openfortivpn", "--version"
  end
end
