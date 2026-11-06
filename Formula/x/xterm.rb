class Xterm < Formula
  desc "Terminal emulator for the X Window System"
  homepage "https://invisible-island.net/xterm/"
  url "https://invisible-mirror.net/archives/xterm/xterm-412.tgz"
  mirror "https://deb.debian.org/debian/pool/main/x/xterm/xterm_412.orig.tar.gz"
  sha256 "b48bc780c1cbc14f6d89269f7e593712af6095876960d650be28b55e5dad65a6"
  license all_of: ["X11", "HPND"]
  compatibility_version 1

  livecheck do
    url "https://invisible-mirror.net/archives/xterm/"
    regex(/href=.*?xterm[._-]v?(\d+(?:\.\d+)*)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "132e8c58a4bec55dad61cd8648aecc0985987e7021f47ee5331d6657ce2b21ff"
  end

  depends_on "pkgconf" => :build
  depends_on "fontconfig"
  depends_on "freetype"
  depends_on "libice"
  depends_on "libx11"
  depends_on "libxaw"
  depends_on "libxext"
  depends_on "libxft"
  depends_on "libxinerama"
  depends_on "libxmu"
  depends_on "libxpm"
  depends_on "libxt"

  uses_from_macos "ncurses"

  deny_network_access!

  def install
    if OS.ohos?
      # OHOS exposes only the legacy SYSV utmp entry points, so xterm's
      # configure probes fail and the utmpx-based sources do not compile.
      # There is no utmp accounting service on OHOS, so disable utmp logging.
      system "./configure", "--disable-silent-rules", "cf_cv_have_utmp=no", *std_configure_args
    else
      system "./configure", "--disable-silent-rules", *std_configure_args
    end
    system "make", "install"
  end

  test do
    %w[koi8rxterm resize uxterm xterm].each do |exe|
      assert_path_exists bin/exe
      assert_predicate bin/exe, :executable?
    end
  end
end
