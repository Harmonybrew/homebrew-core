class Pspg < Formula
  desc "Unix pager optimized for psql"
  homepage "https://github.com/okbob/pspg"
  url "https://github.com/okbob/pspg/archive/refs/tags/5.9.0.tar.gz"
  sha256 "732b39f5dc7ec8327935e2fa06a62899589e0b3e16fd99dc7e5f8259104683c1"
  license "BSD-2-Clause"
  revision 1
  head "https://github.com/okbob/pspg.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1426ab396890ea58a6f3c2d3265c792bb2a53654e7cafb4ef7fa65966c2ed35b"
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
