class Socat < Formula
  desc "SOcket CAT: netcat on steroids"
  homepage "http://www.dest-unreach.org/socat/"
  url "https://distfiles.alpinelinux.org/distfiles/edge/socat-1.8.1.3.tar.gz"
  mirror "http://www.dest-unreach.org/socat/download/socat-1.8.1.3.tar.gz"
  sha256 "06602ffd591e98c75b3dc1d66f0f19136cc666b0b2d95caad987d6ab2cb28097"
  license "GPL-2.0-only"
  compatibility_version 1

  livecheck do
    url "http://www.dest-unreach.org/socat/download/"
    regex(/href=.*?socat[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e4d6eeae93863a91db86ab688338e46a46df8c083e8d379f4769d7d812ceb946"
  end

  depends_on "openssl@3"

  # Test connects to a remote host
  allow_network_access! :test

  def install
    if OS.ohos?
      # OHOS: filan's I_LIST handling clashes with the OHOS headers
      inreplace "filan.c", "#ifdef I_LIST", "#if defined(I_LIST) && !defined(__OHOS__)"
    end

    # NOTE: readline must be disabled as the license is incompatible with GPL-2.0-only,
    # https://www.gnu.org/licenses/gpl-faq.html#AllCompatibility
    args = ["--disable-readline"]
    if OS.ohos?
      # OHOS has no POSIX message queues and its toolchain does not provide resolv.h
      args += ["--disable-posixmq", "ac_cv_header_resolv_h=no"]
    end
    system "./configure", *args, *std_configure_args
    system "make", "install"
  end

  test do
    output = pipe_output("#{bin}/socat - tcp:www.google.com:80", "GET / HTTP/1.0\r\n\r\n")
    assert_match "HTTP/1.0", output.lines.first
  end
end
