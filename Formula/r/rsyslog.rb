class Rsyslog < Formula
  desc "Enhanced, multi-threaded syslogd"
  homepage "https://www.rsyslog.com/"
  url "https://www.rsyslog.com/files/download/rsyslog/rsyslog-8.2610.0.tar.gz"
  sha256 "7bdf95e81ea6c0ee5d586342d57d2a6e395b089fb3c67318a0dc555816de404b"
  license all_of: ["Apache-2.0", "GPL-3.0-or-later", "LGPL-3.0-or-later"]

  livecheck do
    url "https://www.rsyslog.com/downloads/download-v8-stable/"
    regex(/href=.*?rsyslog[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "217b4c146363c0a7b7029b6dcd0783a5907ee5a6c39604c44c29697034763673"
  end

  depends_on "pkgconf" => :build
  depends_on "gnutls"
  depends_on "libestr"
  depends_on "libfastjson"
  depends_on "libyaml"
  depends_on "protobuf-c"
  depends_on "snappy"

  uses_from_macos "curl"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  if OS.ohos?
    # OHOS is musl-based: the utmp accessors and global resolver state are
    # absent, and pthread cancellation is not implemented.  Adapt those code
    # paths without changing the Linux/macOS builds.
    patch do
      file "Patches/rsyslog/0001-ohos-musl-portability.patch"
    end
  end

  def install
    system "./configure", "--enable-imfile",
                          "--enable-usertools",
                          "--enable-diagtools",
                          "--disable-uuid",
                          "--disable-libgcrypt",
                          "--enable-gnutls",
                          *std_configure_args
    if OS.ohos?
      # Modules are dlopen()ed and do not inherit the executable's dependency
      # symbols on OHOS, so link the runtime libraries into them explicitly.
      make_args = ["LIBS=-lestr -lfastjson -lyaml"]
      system "make", *make_args
      system "make", "install", *make_args
    else
      system "make"
      system "make", "install"
    end

    (buildpath/"rsyslog.conf").write <<~CONF
      # minimal config file for receiving logs over UDP port 10514
      $ModLoad imudp
      $UDPServerRun 10514
      *.* #{var}/log/rsyslog-remote.log
    CONF
    etc.install buildpath/"rsyslog.conf"

    (var/"run").mkpath
  end

  unless OS.ohos?
    service do
      run [opt_sbin/"rsyslogd", "-n", "-f", etc/"rsyslog.conf", "-i", var/"run/rsyslogd.pid"]
      keep_alive true
      error_log_path var/"log/rsyslogd.log"
      log_path var/"log/rsyslogd.log"
    end
  end

  test do
    result = shell_output("#{opt_sbin}/rsyslogd -f #{etc}/rsyslog.conf -N 1 2>&1")
    assert_match "End of config validation run", result
  end
end
