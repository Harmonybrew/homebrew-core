class Conserver < Formula
  desc "Allows multiple users to watch a serial console at the same time"
  homepage "https://www.conserver.com/"
  url "https://github.com/bstansell/conserver/releases/download/v8.3.0/conserver-8.3.0.tar.gz"
  sha256 "202b2ace3e14f36bca4de6ccd43cc962a99853c1d50799672ce0ffc5c02f8404"
  license "BSD-3-Clause"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e36e02a42d01b0a114019d1a4c64a86175af95b30e543102568ccd1f523ef828"
  end

  # Harmonybrew: OHOS builds keep openssl@3 to avoid changing the evaluated
  # dependencies/build behavior of the existing formula and bottle.
  depends_on "openssl@3" if OS.ohos?
  depends_on "openssl@4" unless OS.ohos?

  uses_from_macos "krb5"
  uses_from_macos "libxcrypt"

  conflicts_with "uffizzi", because: "both install `console` binaries"

  def install
    system "./configure", "--prefix=#{prefix}", "--with-openssl", "--with-ipv6", "--with-gssapi", "--with-striprealm"
    system "make"
    system "make", "install"
  end

  test do
    console = spawn bin/"console", "-n", "-p", "8000", "test"
    sleep 1
    Process.kill("TERM", console)
    Process.wait(console)
  end
end
