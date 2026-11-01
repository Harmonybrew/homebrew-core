class Nethogs < Formula
  desc "Net top tool grouping bandwidth per process"
  homepage "https://raboof.github.io/nethogs/"
  url "https://github.com/raboof/nethogs/archive/refs/tags/v0.9.0.tar.gz"
  sha256 "5961bef2155c05695d2fe7e79aa11194981b5afd1cad9bf1f259c7f30d5487c3"
  license "GPL-2.0-or-later"

  uses_from_macos "libpcap"
  uses_from_macos "ncurses"

  if OS.ohos?
    # musl-based OHOS lacks the BSD rindex() alias used by the console UI.
    patch do
      file "Patches/nethogs/0001-ohos-use-strrchr.patch"
    end
  end

  def install
    ENV.append "CXXFLAGS", "-std=c++14"
    system "make", "install", "PREFIX=#{prefix}"
  end

  test do
    # Using -V because other nethogs commands need to be run as root
    system sbin/"nethogs", "-V"
  end
end
