class Pspg < Formula
  desc "Unix pager optimized for psql"
  homepage "https://github.com/okbob/pspg"
  url "https://github.com/okbob/pspg/archive/refs/tags/5.9.2.tar.gz"
  sha256 "f86494dfef4f8d8961ea663a746d17dc3aed5fdf8cc79a566423d3b81a1ab857"
  license "BSD-2-Clause"
  head "https://github.com/okbob/pspg.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e0c6b68a7eef10084c917aeefce5d102e9cf050cc64bd7e7af5cef436671faee"
  end

  depends_on "pkgconf" => :build
  depends_on "libpq"
  # muslext supplies getpass(3), which musl libc does not export.
  depends_on "muslext" if OS.ohos?
  depends_on "ncurses"
  depends_on "readline"

  def install
    if OS.ohos?
      ENV.append "CFLAGS", "-include muslext/getpass.h"
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      ENV.append "LIBS", "-lmuslext"
    end

    system "./configure", "--disable-debug",
                          "--prefix=#{prefix}"
    system "make", "install"
  end

  def caveats
    <<~EOS
      Add the following line to your psql profile (e.g. ~/.psqlrc)
        \\setenv PAGER pspg
        \\pset border 2
        \\pset linestyle unicode
    EOS
  end

  test do
    assert_match "pspg-#{version}", shell_output("#{bin}/pspg --version")
  end
end
