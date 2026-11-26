class Screen < Formula
  desc "Terminal multiplexer with VT100/ANSI terminal emulation"
  homepage "https://www.gnu.org/software/screen/"
  url "https://ftpmirror.gnu.org/gnu/screen/screen-5.0.3.tar.gz"
  mirror "https://ftp.gnu.org/gnu/screen/screen-5.0.3.tar.gz"
  sha256 "941c98ffecdca4bff4bbd1cd6f08fbd18967353affc46521040a999dafbd39a2"
  license "GPL-3.0-or-later"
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
