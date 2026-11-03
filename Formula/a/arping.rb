class Arping < Formula
  desc "Utility to check whether MAC addresses are already taken on a LAN"
  homepage "https://github.com/ThomasHabets/arping"
  url "https://github.com/ThomasHabets/arping/archive/refs/tags/arping-2.29.tar.gz"
  sha256 "387955d6ba8eedcf242bb3784bebf8e40fad39703117e21e02cec12820990a5c"
  license "GPL-2.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3562cf2e5fca72c8c98c045e74b2a659219beb75f1d3afed53361cec0955f4ae"
  end

  # OpenHarmony's sys/prctl.h already defines the PR_* constants and struct
  # prctl_mm_map, so upstream's additional linux/prctl.h include is a
  # redefinition error. Keep the upstream source path on other platforms.
  if OS.ohos?
    patch do
      file "Patches/arping/0001-ohos-prctl-headers.patch"
    end
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libnet"

  uses_from_macos "libpcap"

  deny_network_access!

  def install
    system "./bootstrap.sh"
    system "./configure", *std_configure_args.reject { |s| s["--disable-debug"] }
    system "make", "install"
  end

  test do
    system sbin/"arping", "--help"
  end
end
