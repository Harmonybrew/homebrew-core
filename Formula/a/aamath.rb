class Aamath < Formula
  desc "Renders mathematical expressions as ASCII art"
  homepage "https://web.archive.org/web/20260501180020/http://fuse.superglue.se/aamath/"
  url "https://cdn.netbsd.org/pub/pkgsrc/distfiles/aamath-0.3.tar.gz"
  mirror "http://fuse.superglue.se/aamath/aamath-0.3.tar.gz"
  sha256 "9843f4588695e2cd55ce5d8f58921d4f255e0e65ed9569e1dcddf3f68f77b631"
  license "GPL-2.0-only"

  bottle do
    rebuild 2
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3fdf8171364676fef1a018b097607b8988b9ad536104ccaccde316644e4c8713"
  end

  # Last release on 2005-06-22 and requires non-upstreamed patch to build.
  # As of deprecation date, homepage is down and HTTP-only.
  deprecate! date: "2026-07-17", because: :unmaintained
  disable! date: "2027-01-05", because: :unmaintained

  uses_from_macos "bison" => :build # for yacc
  uses_from_macos "flex" => :build
  uses_from_macos "libedit" # readline's license is incompatible with GPL-2.0-only

  # Fix build on clang; patch by Homebrew team
  # https://github.com/Homebrew/homebrew/issues/23872
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/1cf441a0/Patches/aamath/0.3.patch"
    sha256 "9443881d7950ac8d2da217a23ae3f2c936fbd6880f34dceba717f1246d8608f1"
  end

  deny_network_access!

  def install
    unless OS.mac?
      inreplace "Makefile" do |s|
        s.change_make_var! "CFLAGS", "#{s.get_make_var("CFLAGS")} -I#{formula_opt_libexec("libedit")}/include"
        s.change_make_var! "LFLAGS", "#{s.get_make_var("LFLAGS")} -L#{formula_opt_libexec("libedit")}/lib"
      end
    end

    ENV.deparallelize
    system "make"

    bin.install "aamath"
    man1.install "aamath.1"
    prefix.install "testcases"
  end

  test do
    s = pipe_output(bin/"aamath", (prefix/"testcases").read, 0)
    assert_match "f(x + h) = f(x) + h f'(x)", s
  end
end
