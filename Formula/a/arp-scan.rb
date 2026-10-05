class ArpScan < Formula
  desc "ARP scanning and fingerprinting tool"
  homepage "https://github.com/royhills/arp-scan"
  url "https://github.com/royhills/arp-scan/archive/refs/tags/1.10.0.tar.gz"
  sha256 "204b13487158b8e46bf6dd207757a52621148fdd1d2467ebd104de17493bab25"
  license all_of: [
    "GPL-3.0-or-later",
    "BSD-3-Clause", # mt19937ar.c
    "ISC", # strlcpy.c (Linux)
  ]

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c1abc2a77d9838860f0557bab75e1a30b4123ebc38abef59b06c28adf198f17c"
  end

  head do
    url "https://github.com/royhills/arp-scan.git", branch: "master"

    depends_on "autoconf" => :build unless OS.ohos?
    depends_on "automake" => :build unless OS.ohos?
  end

  # OHOS builds from the GitHub source archive, which has no generated
  # `configure`, so the autotools are needed for stable builds too (upstream's
  # release tarball ships `configure` and only needs them for HEAD).
  depends_on "autoconf" => :build if OS.ohos?
  depends_on "automake" => :build if OS.ohos?

  uses_from_macos "libpcap"

  conflicts_with "arp-scan-rs", because: "both install `arp-scan` binaries"

  def install
    system "autoreconf", "--force", "--install", "--verbose" if build.head? || OS.ohos?
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  test do
    system bin/"arp-scan", "-V"
  end
end
