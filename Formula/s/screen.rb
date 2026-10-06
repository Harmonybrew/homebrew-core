class Screen < Formula
  desc "Terminal multiplexer with VT100/ANSI terminal emulation"
  homepage "https://www.gnu.org/software/screen/"
  url "https://ftpmirror.gnu.org/gnu/screen/screen-5.0.2.tar.gz"
  mirror "https://ftp.gnu.org/gnu/screen/screen-5.0.2.tar.gz"
  sha256 "ca9a2c7e240919bc7ac12124593ae4529bb4eb5f7349d8857829b7e3f0b3b332"
  license "GPL-3.0-or-later"
  revision 2
  head "https://git.savannah.gnu.org/git/screen.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5a17997f6b7403dac7dd486b759d94b1e0504e2c8e4ccdf77ab703b09a92f21d"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build

  uses_from_macos "libxcrypt"
  uses_from_macos "ncurses"

  on_linux do
    depends_on "linux-pam"
  end

  # HarmonyOS: TIOCPKT is unsupported and poll/getpwuid behave differently on OHOS,
  # so screen needs this harmony-specific patch. Not applied on other platforms.
  if OS.ohos?
    patch do
      file "Patches/screen/0001-fix-harmonyos.patch"
    end
  end

  def install
    args = %W[
      --mandir=#{man}
      --infodir=#{info}
      --enable-pam
    ]

    system "./autogen.sh"

    # Exclude unrecognized options
    std_args = std_configure_args.reject { |s| s["--disable-debug"] || s["--disable-dependency-tracking"] }
    system "./configure", *args, *std_args
    system "make", "install"
  end

  test do
    system bin/"screen", "-h"
  end
end
