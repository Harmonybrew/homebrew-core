class Ssocr < Formula
  desc "Seven Segment Optical Character Recognition"
  homepage "https://www.unix-ag.uni-kl.de/~auerswal/ssocr/"
  url "https://www.unix-ag.uni-kl.de/~auerswal/ssocr/ssocr-2.26.0.tar.bz2"
  sha256 "d58f60ece1951755e1355cd0eeeb9545318ac9bb067de6afd62598f9f4c9f406"
  license "GPL-3.0-or-later"
  head "https://github.com/auerswal/ssocr.git", branch: "master"

  livecheck do
    url :homepage
    regex(/href=.*?ssocr[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c39c93583f94e36cbf876a5a528441e2d4813b67bf6e880c81719938a22fcc7a"
  end

  depends_on "pkgconf" => :build
  depends_on "imlib2"

  def install
    system "make", "install", "PREFIX=#{prefix}"
  end

  test do
    # A seven-segment "431432"; drawn here because fetching a sample image hangs on some runners
    display = <<~DIGITS
      ..............#######..........................#######....#######...
      ..#.......#..........#..........#..#.......#..........#..........#..
      ..#.......#..........#..........#..#.......#..........#..........#..
      ..#.......#..........#..........#..#.......#..........#..........#..
      ..#.......#..........#..........#..#.......#..........#..........#..
      ..#.......#..........#..........#..#.......#..........#..........#..
      ...#######....#######...............#######....#######....#######...
      ..........#..........#..........#..........#..........#..#..........
      ..........#..........#..........#..........#..........#..#..........
      ..........#..........#..........#..........#..........#..#..........
      ..........#..........#..........#..........#..........#..#..........
      ..........#..........#..........#..........#..........#..#..........
      ..............#######..........................#######....#######...
    DIGITS

    rows = display.lines.map(&:chomp)
    (testpath/"digits.pbm").write <<~PBM
      P1
      #{rows.first.length} #{rows.length}
      #{rows.join("\n").tr(".#", "01")}
    PBM

    assert_equal "431432", shell_output("#{bin}/ssocr -T #{testpath}/digits.pbm").chomp
  end
end
