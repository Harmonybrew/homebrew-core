class Xterm < Formula
  desc "Terminal emulator for the X Window System"
  homepage "https://invisible-island.net/xterm/"
  url "https://invisible-mirror.net/archives/xterm/xterm-413.tgz"
  mirror "https://deb.debian.org/debian/pool/main/x/xterm/xterm_413.orig.tar.gz"
  sha256 "c7f6b6dd9aeab68e8cf23f152b10a39d36629c8e81b501703980242644de086e"
  license all_of: ["X11", "HPND"]
  compatibility_version 1

  livecheck do
    url "https://invisible-mirror.net/archives/xterm/"
    regex(/href=.*?xterm[._-]v?(\d+(?:\.\d+)*)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0f4e30ae003a31e3571ccba9a0eaff38101e092197725db2f61edce86638a5b4"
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
  # muslext supplies the utmpx accessors, which musl libc does not export.
  depends_on "muslext" if OS.ohos?

  uses_from_macos "ncurses"

  deny_network_access!

  def install
    if OS.ohos?
      ENV.append "CFLAGS", "-include muslext/utmpx.h"
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      ENV.append "LIBS", "-lmuslext"
    end

    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  test do
    %w[koi8rxterm resize uxterm xterm].each do |exe|
      assert_path_exists bin/exe
      assert_predicate bin/exe, :executable?
    end
  end
end
