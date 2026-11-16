class Rmlint < Formula
  desc "Extremely fast tool to remove dupes and other lint from your filesystem"
  homepage "https://rmlint.readthedocs.io/en/master/"
  url "https://github.com/sahib/rmlint/archive/refs/tags/v2.11.0.tar.gz"
  sha256 "e7a20caf7f0162791f947a89931de76750daadd72be7719477278f3e949f00df"
  license "GPL-3.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7dd49b39619bd7cf5d0e2e3bdb6dac7ba006065a6dc20ae764f7d51bdb0de7fa"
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

  deny_network_access!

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

    system "scons", "--without-gui"
    bin.install "rmlint"
    man1.install "docs/_build/man/rmlint.1"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/rmlint --version 2>&1")

    files = testpath/"files"
    files.mkpath
    (files/"first.txt").write("duplicate")
    (files/"second.txt").write("duplicate")
    (files/"unique.txt").write("unique")
    output = shell_output("#{bin}/rmlint -T df -o json:stdout #{files}")
    duplicates = JSON.parse(output)[1...-1]
    assert_equal %w[first.txt second.txt].map { |name| (files/name).to_s }.sort,
                 duplicates.map { |entry| entry.fetch("path") }.sort
  end
end
