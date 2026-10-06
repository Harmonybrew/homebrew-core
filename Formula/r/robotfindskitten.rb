class Robotfindskitten < Formula
  desc "Zen Simulation of robot finding kitten"
  homepage "https://robotfindskitten.org/"
  url "https://downloads.sourceforge.net/project/rfk/robotfindskitten-POSIX/ship_it_anyway/robotfindskitten-2.8284271.702.tar.gz"
  sha256 "020172e4f4630f7c4f62c03b6ffe2eeeba5637b60374d3e6952ae5816a9f99af"
  license "GPL-2.0-or-later"
  revision 1

  livecheck do
    url :stable
    regex(/^(\d+(?:\.\d+)+)$/i) # Exclude tags that start with `v`
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "284b250b119ff6a3c82020257e158ab8ac8cf1142faf2933b774a2216f4509ae"
  end

  head do
    url "https://codeberg.org/robotfindskitten/robotfindskitten.git", branch: "main"

    # Used for building shipped robotfindskitten.info from robotfindskitten.texi
    depends_on "texinfo" => :build
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build

  uses_from_macos "ncurses"

  def install
    system "autoreconf", "--force", "--install", "--verbose"
    system "./configure", *std_configure_args
    system "make", "install", "execgamesdir=#{bin}"
  end

  test do
    assert_equal "robotfindskitten: #{version}",
      shell_output("#{bin}/robotfindskitten -V").chomp
  end
end
