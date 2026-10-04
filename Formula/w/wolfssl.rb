class Wolfssl < Formula
  desc "Embedded SSL Library written in C"
  homepage "https://www.wolfssl.com"
  # Git checkout automatically enables extra hardening flags
  # Ref: https://github.com/wolfSSL/wolfssl/blob/master/m4/ax_harden_compiler_flags.m4#L71
  url "https://github.com/wolfSSL/wolfssl.git",
      tag:      "v5.9.4-stable",
      revision: "3c5eead44904df64e6a5a1f4ebdce377d35a849a"
  license "GPL-3.0-or-later"
  compatibility_version 2
  head "https://github.com/wolfSSL/wolfssl.git", branch: "master"

  livecheck do
    url :stable
    regex(/v?(\d+(?:\.\d+)+)[._-]stable/i)
    strategy :github_latest
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1da0291b47f7809eca03f87ce0fc46764c9169d1771cfbfa412888cc0e3a63f1"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build

  deny_network_access!

  if OS.ohos?
    # OpenHarmony's musl defines the PTHREAD_CANCEL_* constants but does not
    # provide pthread_setcancelstate(). wolfSSL's RNG auto-lock code tests only
    # the constants, so the call survives into libwolfssl.so as an undefined
    # symbol, and OHOS's lld rejects that when linking executables because it
    # defaults to --no-allow-shlib-undefined. Treat OHOS as a platform without
    # cancellation, which is already what the configure probe for the RNG fork
    # handlers concluded.
    patch do
      file "Patches/wolfssl/0001-ohos-avoid-missing-pthread-setcancelstate.patch"
    end
  end

  def install
    args = %W[
      --infodir=#{info}
      --mandir=#{man}
      --sysconfdir=#{etc}
      --disable-bump
      --disable-earlydata
      --disable-examples
      --disable-fortress
      --disable-md5
      --disable-silent-rules
      --disable-sniffer
      --disable-webserver
      --enable-all
      --enable-reproducible-build
    ]

    # https://github.com/wolfSSL/wolfssl/issues/8148
    args << "--disable-armasm" if OS.linux? && Hardware::CPU.arm?

    # Extra flag is stated as a needed for the Mac platform.
    # https://www.wolfssl.com/docs/wolfssl-manual/ch2/
    # Also, only applies if fastmath is enabled.
    ENV.append_to_cflags "-mdynamic-no-pic" if OS.mac?

    system "./autogen.sh"
    system "./configure", *args, *std_configure_args
    system "make"
    system "make", "check"
    system "make", "install"
  end

  test do
    system bin/"wolfssl-config", "--cflags", "--libs", "--prefix"
  end
end
