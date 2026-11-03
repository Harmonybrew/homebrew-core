class Bmon < Formula
  desc "Interface bandwidth monitor"
  homepage "https://github.com/tgraf/bmon"
  url "https://github.com/Jafaral/bmon/archive/refs/tags/v5.0.tar.gz"
  sha256 "cd7f5fb366a8c32c0e33c79a5daae78edd273993d0edf1036638f269400cf012"
  license "BSD-2-Clause"
  head "https://github.com/tgraf/bmon.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2c1d139cc581dff97ab3646ae01547d1ff0914eafb54d4e3ec4744e5fc670ddc"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "pkgconf" => :build
  depends_on "confuse"

  uses_from_macos "ncurses"

  on_linux do
    depends_on "libnl"
  end

  deny_network_access!

  def install
    system "./autogen.sh"
    system "./configure", "--mandir=#{man}", *std_configure_args
    system "make", "install"
  end

  test do
    system bin/"bmon", "-o", "ascii:quitafter=1"
  end
end
