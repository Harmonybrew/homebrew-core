class Makepkg < Formula
  desc "Compile and build packages suitable for installation with pacman"
  homepage "https://wiki.archlinux.org/title/Makepkg"
  url "https://gitlab.archlinux.org/pacman/pacman.git",
      tag:      "v7.1.0",
      revision: "5683f8477a0afcc6b331766175a83445b2dcfe89"
  license "GPL-2.0-or-later"
  head "https://gitlab.archlinux.org/pacman/pacman.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "37a23ec71f62c1e9ba318088f66aed3f861b8008a96d94b704cc5b4a86f5a763"
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "bash" # bash >= 4.4.0. On Linux, only needed for RHEL 7 ELS (ends 2029-05-31)
  depends_on "fakeroot"
  depends_on "gettext" # runs gettext command
  depends_on "libarchive"
  depends_on "openssl@4"

  uses_from_macos "m4" => :build
  uses_from_macos "python" => :build
  uses_from_macos "curl"
  uses_from_macos "libxslt"

  if OS.ohos?
    # OHOS uses musl libc, which does not provide GNU gettext in libc. The
    # pacman command-line tools must therefore link libintl explicitly.
    patch do
      file "Patches/makepkg/0001-ohos-link-libintl.patch"
    end

    # Homebrew on OHOS runs as root, while upstream makepkg refuses to run
    # as root. Allow it with a warning so the test and normal use work.
    patch do
      file "Patches/makepkg/0002-ohos-allow-root.patch"
    end
  end

  on_sonoma :or_older do
    depends_on "coreutils" # for sha256sum
  end

  def install
    ENV["XML_CATALOG_FILES"] = etc/"xml/catalog"

    args = %W[
      -Dmakepkg-template-dir=#{share}/makepkg-template
      -Dsysconfdir=#{etc}
      -Dlocalstatedir=#{var}
      -Ddoc=disabled
    ]
    args << "-Di18n=false" if OS.mac?

    system "meson", "setup", "build", *args, *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    sha256 = "81d6c6a5cb77ba35b89c91004c04a907a1ca6b05de5c048655672f3478340471"
    (testpath/"PKGBUILD").write <<~EOS
      pkgname=androidnetworktester
      pkgname=test
      arch=('any')
      source=(https://storage.googleapis.com/google-code-archive-downloads/v2/code.google.com/androidnetworktester/10kb.txt)
      pkgrel=0
      pkgver=0
      sha256sums=('#{sha256}')
    EOS
    assert_match "sha256sums=('#{sha256}')", shell_output("#{bin}/makepkg --nodeps --geninteg 2>&1")
  end
end
