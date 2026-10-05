class Stunnel < Formula
  desc "SSL tunneling program"
  homepage "https://www.stunnel.org/"
  url "https://www.stunnel.org/downloads/stunnel-5.82.tar.gz"
  sha256 "8e7438ccd6b3a2ab05182d0846e112a56a7f557ecdee40de07bf67820008bef7"
  license "GPL-2.0-or-later"
  revision 1

  livecheck do
    url "https://www.stunnel.org/downloads.html"
    regex(/href=.*?stunnel[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "02c8e3737dd7dc3ad18f97b0c6a0a9bf844c9bc4f48526f9d19a389ae5077ff3"
  end

  depends_on "openssl@4"

  deny_network_access!

  def install
    openssl = "openssl@4"
    system "./configure", "--disable-libwrap",
                          "--disable-silent-rules",
                          "--disable-systemd",
                          "--sysconfdir=#{etc}",
                          "--localstatedir=#{var}",
                          "--mandir=#{man}",
                          "--with-ssl=#{formula_opt_prefix(openssl)}",
                          *std_configure_args
    system "make", "install"

    # This programmatically recreates pem creation used in the tools Makefile
    # which would usually require interactivity to resolve.
    cd "tools" do
      system "dd", "if=/dev/urandom", "of=stunnel.rnd", "bs=256", "count=1"
      system "#{formula_opt_bin(openssl)}/openssl", "req",
        "-new", "-x509",
        "-days", "365",
        "-rand", "stunnel.rnd",
        "-config", "openssl.cnf",
        "-out", "stunnel.pem",
        "-keyout", "stunnel.pem",
        "-sha256",
        "-subj", "/C=PL/ST=Mazovia Province/L=Warsaw/O=Stunnel Developers/OU=Provisional CA/CN=localhost/"
      chmod 0600, "stunnel.pem"
      (etc/"stunnel").install "stunnel.pem"
    end
  end

  def caveats
    <<~EOS
      A bogus SSL server certificate has been installed to:
        #{etc}/stunnel/stunnel.pem

      This certificate will be used by default unless a config file says otherwise!
      Stunnel will refuse to load the sample configuration file if left unedited.

      In your stunnel configuration, specify a SSL certificate with
      the "cert =" option for each service.

      To use Stunnel with Homebrew services, make sure to set "foreground = yes" in
      your Stunnel configuration.
    EOS
  end

  service do
    run [opt_bin/"stunnel"]
  end

  test do
    user = if OS.mac?
      "nobody"
    elsif OS.ohos? && ENV["USER"].to_s.empty?
      # The OHOS CI runner does not set `USER`, which would leave an empty
      # `setuid`/`setgid` and make stunnel refuse to start.
      Etc.getpwuid(Process.uid).name
    else
      ENV["USER"]
    end
    # Harmonybrew: stunnel only writes to stderr in foreground mode, so OHOS
    # needs `foreground = yes` to capture the startup log instead of syslog.
    foreground = "foreground = yes" if OS.ohos?
    (testpath/"tstunnel.conf").write <<~CONF
      cert = #{etc}/stunnel/stunnel.pem
      #{foreground}

      setuid = #{user}
      setgid = #{user}

      [pop3s]
      accept  = 995
      connect = 110

      [imaps]
      accept  = 993
      connect = 143
    CONF

    # Harmonybrew: foreground mode keeps running, so bound the OHOS test runtime.
    command = OS.ohos? ? "timeout 1s #{bin}/stunnel" : "#{bin}/stunnel"
    assert_match "successful", pipe_output("#{command} #{testpath}/tstunnel.conf 2>&1")
  end
end
