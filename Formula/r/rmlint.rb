class Rmlint < Formula
  desc "Extremely fast tool to remove dupes and other lint from your filesystem"
  homepage "https://rmlint.readthedocs.io/en/master/"
  url "https://github.com/sahib/rmlint/archive/refs/tags/v2.10.4.tar.gz"
  sha256 "cecb379b64e2abad7350db7030b945b5b0d021e7f9a1e8f14725ebffe049d041"
  license "GPL-3.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5761f410341f96932455ee751ec42374ab32d6d5a9580885ff3a67103cad095d"
  end

  depends_on "gettext" => :build
  depends_on "pkgconf" => :build
  depends_on "scons" => :build
  depends_on "sphinx-doc" => :build
  depends_on "gettext" if OS.ohos?
  depends_on "glib"
  depends_on "json-glib"

  on_macos do
    depends_on "gettext"
  end

  on_linux do
    depends_on "elfutils"
    depends_on "util-linux"
  end

  def install
    if OS.linux?
      ENV.append_to_cflags "-I#{formula_opt_include("util-linux")}"
      ENV.append_to_cflags "-I#{formula_opt_include("elfutils")}"
      ENV.append "LDFLAGS", "-Wl,-rpath=#{formula_opt_lib("elfutils")}"
      ENV.append "LDFLAGS", "-Wl,-rpath=#{formula_opt_lib("glib")}"
      ENV.append "LDFLAGS", "-Wl,-rpath=#{formula_opt_lib("json-glib")}"
      ENV.append "LDFLAGS", "-Wl,-rpath=#{formula_opt_lib("util-linux")}"
    end

    if OS.ohos?
      # The OHOS sysroot ships a stub libintl.h without gettext() prototypes.
      # Point the scons build at Homebrew gettext and add its runtime path.
      ENV.append_to_cflags "-I#{formula_opt_include("gettext")}"
      ENV.append "LDFLAGS", "-Wl,-rpath=#{formula_opt_lib("gettext")}"
    end

    system "scons", "config"
    system "scons"
    bin.install "rmlint"
    man1.install "docs/_build/man/rmlint.1"
  end

  test do
    (testpath/"1.txt").write("1")
    (testpath/"2.txt").write("1")
    assert_match "# Duplicate(s):", shell_output(bin/"rmlint")
  end
end
