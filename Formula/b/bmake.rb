class Bmake < Formula
  desc "Portable version of NetBSD make(1)"
  homepage "https://www.crufty.net/help/sjg/bmake.html"
  url "https://www.crufty.net/ftp/pub/sjg/bmake-20261212.tar.gz"
  sha256 "a28f0b96120463a00cc6760a9d7b3bda312ba7ef7bf94d745d01ede6e7477bb9"
  license "BSD-3-Clause"

  livecheck do
    url "https://www.crufty.net/ftp/pub/sjg/"
    regex(/href=.*?bmake[._-]v?(\d{6,8})\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c48821f89f17c8769b38d2dd804f5101fdb3e1158f7d85a5753114270445fbe7"
  end

  uses_from_macos "bc-gh" => :build

  def install
    # OHOS: boot-strap's install step runs the in-tree unit tests via
    # `Bmake test ... || exit 1`, which fail because the OHOS build sandbox
    # denies reading "/". Drop that invocation so installation does not abort.
    # Upstream has no such workaround.
    if OS.ohos?
      inreplace "boot-strap", "Bmake test TEST_MAKE=$objdir/bmake \"$@\" || exit 1", ""
    end

    # -DWITHOUT_PROG_LINK means "don't symlink as bmake-VERSION."
    # shell-ksh test segfaults since macOS 11.
    broken_tests = %w[shell-ksh]
    if OS.linux?
      # The sandbox denies reading "/", which these unit tests and "bmake -r -m /" need
      ENV["MK_AUTO_OBJ"] = "no"
      broken_tests += %w[dir opt-chdir opt-where-am-i varname-dot-curdir varname-dot-path]
    end
    ENV["BROKEN_TESTS"] = broken_tests.join(" ")

    args = ["--prefix=#{prefix}", "-DWITHOUT_PROG_LINK", "--install"]
    system "sh", "boot-strap", *args
  end

  test do
    (testpath/"Makefile").write <<~MAKE
      all: hello

      hello:
      	@echo 'Test successful.'

      clean:
      	rm -rf Makefile
    MAKE
    system bin/"bmake"
    system bin/"bmake", "clean"
  end
end
