class Utftex < Formula
  desc "Pretty print math in monospace fonts, using a TeX-like syntax"
  homepage "https://github.com/bartp5/libtexprintf"
  url "https://github.com/bartp5/libtexprintf/archive/refs/tags/v1.31.tar.gz"
  sha256 "265b15619c287119a73269a0d309587f697960867d01827e769826bf86a12216"
  license "GPL-3.0-only"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "577c29025674ba3aa566c7f2c00bcd124fa792ef37386062ef744d33143e040e"
  end

  # OHOS builds from the GitHub source archive, which has no generated
  # `configure`, so the autotools are needed for stable builds too (upstream's
  # release tarball ships `configure` and does not depend on them).
  depends_on "autoconf" => :build if OS.ohos?
  depends_on "automake" => :build if OS.ohos?
  depends_on "libtool" => :build if OS.ohos?

  def install
    # OHOS builds from the source archive and must run `autogen.sh` to generate
    # the build system; upstream's release tarball already ships the generated
    # `configure`.
    system "./autogen.sh" if OS.ohos?
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  test do
    system bin/"utftex", "\\left(\\frac{hello}{world}\\right)"
  end
end
