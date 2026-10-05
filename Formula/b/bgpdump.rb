class Bgpdump < Formula
  desc "C library for analyzing MRT/Zebra/Quagga dump files"
  homepage "https://github.com/RIPE-NCC/bgpdump/wiki"
  url "https://github.com/RIPE-NCC/bgpdump/archive/refs/tags/v1.6.2.tar.gz"
  sha256 "415692c173a84c48b1e927a6423a4f8fd3e6359bc3008c06b7702fe143a76223"
  license "GPL-2.0-only"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "76f1c57b510f85f949e423b93c9ea0fb1121bf963ef39f1092c92876feb7ad0d"
  end

  # OHOS builds from the GitHub source archive, which has no generated
  # `configure`, so autoconf is needed for stable builds too (upstream's
  # release tarball ships `configure` and does not depend on it).
  depends_on "autoconf" => :build if OS.ohos?

  uses_from_macos "bzip2"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  def install
    # OHOS builds from the source archive and must bootstrap it; upstream's
    # release tarball already ships the generated `configure`.
    system "./bootstrap.sh" if OS.ohos?
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make"
    system "make", "install"
  end

  test do
    system bin/"bgpdump", "-T"
  end
end
