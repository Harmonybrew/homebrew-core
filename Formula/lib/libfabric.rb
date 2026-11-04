class Libfabric < Formula
  desc "OpenFabrics libfabric"
  homepage "https://ofiwg.github.io/libfabric/"
  url "https://github.com/ofiwg/libfabric/releases/download/v2.7.0/libfabric-2.7.0.tar.bz2"
  sha256 "366000427e194d4ce22e272519b608afbebb1fc9915bcf5da924157a8a47fe10"
  license any_of: ["BSD-2-Clause", "GPL-2.0-only"]
  head "https://github.com/ofiwg/libfabric.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7b55d4d257bec10c53044d981eb32bbca341786b33a75a8ede5dd03037ffc996"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool"  => :build

  if OS.ohos?
    # OHOS musl does not provide pthread_setaffinity_np(), so fall back to
    # the portable implementation that upstream already uses on Apple.
    patch do
      file "Patches/libfabric/0001-ohos-avoid-pthread-setaffinity-np.patch"
    end
  end

  on_macos do
    conflicts_with "mpich", because: "both install `fabric.h`"
  end

  def install
    system "autoreconf", "--force", "--install", "--verbose"
    if OS.ohos?
      # These providers need Linux kernel interfaces or <fstab.h>, neither of
      # which is available in the OHOS sysroot. They are optional, so disable
      # them while keeping the portable sockets/tcp/udp/rxm providers.
      system "./configure", "--disable-silent-rules",
             "--disable-monitor", "--disable-lnx", "--disable-dmabuf_peer_mem",
             *std_configure_args
    else
      system "./configure", "--disable-silent-rules", *std_configure_args
    end
    system "make", "install"
  end

  test do
    assert_match "provider: sockets", shell_output("#{bin}/fi_info")
  end
end
