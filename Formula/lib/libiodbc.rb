class Libiodbc < Formula
  desc "Database connectivity layer based on ODBC. (alternative to unixodbc)"
  homepage "https://www.iodbc.org/"
  url "https://github.com/openlink/iODBC/archive/refs/tags/v3.52.16.tar.gz"
  sha256 "a0cf0375b462f98c0081c2ceae5ef78276003e57cdf1eb86bd04508fb62a0660"
  license any_of: ["BSD-3-Clause", "LGPL-2.0-only"]

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c7698e06e6a557c35fbfb5ba405f2d47677cce2ca684de2cc0fc1f8ec34d6317"
  end

  keg_only "it conflicts with `unixodbc`"

  # OHOS builds from the GitHub source archive, which does not ship a generated
  # `configure`, so the autotools are needed to run `autogen.sh`; upstream's
  # release tarball ships `configure` and does not depend on them.
  depends_on "autoconf" => :build if OS.ohos?
  depends_on "automake" => :build if OS.ohos?
  depends_on "libtool" => :build if OS.ohos?

  def install
    # OHOS builds from the source archive and must generate the build system
    # with `autogen.sh` first; upstream's release tarball already ships the
    # generated `configure`.
    system "./autogen.sh" if OS.ohos?
    system "./configure", "--prefix=#{prefix}"
    system "make", "install"
  end

  test do
    system bin/"iodbc-config", "--version"
  end
end
