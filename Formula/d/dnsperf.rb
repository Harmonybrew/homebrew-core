class Dnsperf < Formula
  desc "Measure DNS performance by simulating network conditions"
  homepage "https://www.dns-oarc.net/tools/dnsperf"
  url "https://www.dns-oarc.net/files/dnsperf/dnsperf-2.16.0.tar.gz"
  sha256 "6bccbd6949a4616442fdabb8a93d20011f5fbc2e5492d467e612a16aa39426e2"
  license "Apache-2.0"

  livecheck do
    url :homepage
    regex(/href=.*?dnsperf[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "12de66c4dcd4da2b184a5b39aad635526b3510dfeebe2a52a7178416e19fa9bc"
  end

  depends_on "pkgconf" => :build
  depends_on "concurrencykit"
  depends_on "ldns"
  depends_on "libnghttp2"
  depends_on "openssl@4"

  deny_network_access!

  if OS.ohos?
    # OpenHarmony's musl libc always uses the XSI strerror_r() signature, and
    # libnghttp2 headers are not on the default include path; fix both at once.
    patch do
      file "Patches/dnsperf/0001-ohos-musl-libc.patch"
    end
  end

  def install
    system "./configure", "--prefix=#{prefix}"
    system "make"
    system "make", "install"
  end

  test do
    system bin/"dnsperf", "-h"
    system bin/"resperf", "-h"
  end
end
