class Haproxy < Formula
  desc "Reliable, high performance TCP/HTTP load balancer"
  homepage "https://www.haproxy.org/"
  url "https://www.haproxy.org/download/3.5/src/haproxy-3.5.2.tar.gz"
  sha256 "c20a9f99784f39ca0f198df0220db84ce6be2c80bed7d4cd17c5401c8992b9ea"
  license "GPL-2.0-or-later" => { with: "openvpn-openssl-exception" }

  livecheck do
    url :homepage
    regex(/href=.*?haproxy[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "81448f08778cefb79374d4236641f86f4efaa916693aee591ae777559a4f60b1"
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

  service do
    run [opt_bin/"haproxy", "-f", etc/"haproxy.cfg"]
    keep_alive true
    log_path var/"log/haproxy.log"
    error_log_path var/"log/haproxy.log"
  end

  test do
    system bin/"haproxy", "-v"
  end
end
