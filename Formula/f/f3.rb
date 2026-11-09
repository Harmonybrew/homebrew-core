class F3 < Formula
  desc "Test various flash cards"
  homepage "https://fight-flash-fraud.readthedocs.io/en/latest/"
  url "https://github.com/AltraMayor/f3/archive/refs/tags/v10.0.tar.gz"
  sha256 "ce54275b7793f97391583ede33c1d87590901d8da20cce604b1f07a029aefc67"
  license "GPL-3.0-only"
  revision 1
  head "https://github.com/AltraMayor/f3.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "48cba3c8ad27cd233084afd1cedff60678cd405d1e79fa6554674e9c31da0af1"
  end

  on_macos do
    depends_on "argp-standalone"
  end

  if OS.ohos?
    # muslext supplies argp; gettext provides libintl.
    depends_on "gettext"
    depends_on "muslext"
  end

  def install
    args = []
    args << "ARGP=#{formula_opt_prefix("argp-standalone")}" if OS.mac?
    if OS.ohos?
      # The Makefile treats Linux as glibc and skips ARGP, so force its
      # non-glibc branch and link muslext instead.
      args << "OS=OHOS"
      args << "LDFLAGS=-lmuslext"
    end
    system "make", "all", *args
    bin.install %w[build/f3read build/f3write]
    man1.install "man/f3read.1"
    man1.install_symlink "f3read.1" => "f3write.1"
  end

  test do
    system bin/"f3read", testpath
  end
end
