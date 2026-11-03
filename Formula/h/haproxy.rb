class Haproxy < Formula
  desc "Reliable, high performance TCP/HTTP load balancer"
  homepage "https://www.haproxy.org/"
  url "https://www.haproxy.org/download/3.4/src/haproxy-3.4.7.tar.gz"
  sha256 "ccfd342f3724c2cd659574044d788f44e20b212467c6bd5edbbfc517a2775dca"
  license "GPL-2.0-or-later" => { with: "openvpn-openssl-exception" }

  livecheck do
    url :homepage
    regex(/href=.*?haproxy[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "51ffaed35f6c64b12d9098961b324fed0e36a956ed2eb84738188349a4a9ed9f"
  end

  depends_on "openssl@4"
  depends_on "pcre2"

  uses_from_macos "libxcrypt"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  deny_network_access!

  def install
    args = %w[
      USE_PCRE2=1
      USE_PCRE2_JIT=1
      USE_OPENSSL=1
      USE_PROMEX=1
      USE_QUIC=1
      USE_ZLIB=1
    ]

    target = if OS.mac?
      "osx"
    else
      "linux-glibc"
    end

    if OS.ohos?
      # OHOS is musl-based, so use the musl target instead of linux-glibc.
      target = "linux-musl"

      # OHOS libc does not provide the GNU pthread CPU-affinity API
      # (pthread_setaffinity_np), which the Linux targets enable by default.
      # Disable this optional feature to let haproxy link on OHOS.
      args << "USE_CPU_AFFINITY="
    end

    args << "TARGET=#{target}"

    # We build generic since the Makefile.osx doesn't appear to work
    system "make", *args
    man1.install "doc/haproxy.1"
    bin.install "haproxy"
  end

  unless OS.ohos?
    service do
      run [opt_bin/"haproxy", "-f", etc/"haproxy.cfg"]
      keep_alive true
      log_path var/"log/haproxy.log"
      error_log_path var/"log/haproxy.log"
    end
  end

  test do
    system bin/"haproxy", "-v"
  end
end
