class Screen < Formula
  desc "Terminal multiplexer with VT100/ANSI terminal emulation"
  homepage "https://www.gnu.org/software/screen/"
  url "https://ftpmirror.gnu.org/screen/screen-5.0.4.tar.gz"
  mirror "https://ftp.gnu.org/gnu/screen/screen-5.0.4.tar.gz"
  sha256 "8abd465f20e7f5e0eb506557bfdb8f9dea411667a34403aad20b6391c718aa21"
  license "GPL-3.0-or-later"
  head "https://git.savannah.gnu.org/git/screen.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a5b78febcfdc26075e6130f74214ee33f9f7c0a161e311b96fabd043040fc2a4"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build

  uses_from_macos "libxcrypt"
  uses_from_macos "ncurses"

  on_linux do
    depends_on "linux-pam"
  end

  deny_network_access!

  # OHOS lacks working TIOCPKT/poll/getpwuid and differs in socket and
  # directory-permission semantics, so screen needs this OHOS-specific patch.
  # Not applied on other platforms.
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
