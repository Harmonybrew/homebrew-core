class F3 < Formula
  desc "Test various flash cards"
  homepage "https://fight-flash-fraud.readthedocs.io/en/latest/"
  url "https://github.com/AltraMayor/f3/archive/refs/tags/v10.0.tar.gz"
  sha256 "ce54275b7793f97391583ede33c1d87590901d8da20cce604b1f07a029aefc67"
  license "GPL-3.0-only"
  revision 2
  head "https://github.com/AltraMayor/f3.git", branch: "master"

  on_macos do
    depends_on "argp-standalone"
  end

  if OS.ohos?
    # OHOS has no argp in libc; use the standalone implementation.
    depends_on "argp-standalone"
    depends_on "gettext"
  end

  def install
    args = []
    args << "ARGP=#{formula_opt_prefix("argp-standalone")}" if OS.mac? || OS.ohos?
    if OS.ohos?
      # The Makefile treats Linux as glibc and skips ARGP, so force its
      # non-glibc branch and link the standalone argp.
      args << "OS=OHOS"
      args << "LDFLAGS=-largp -lintl"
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
