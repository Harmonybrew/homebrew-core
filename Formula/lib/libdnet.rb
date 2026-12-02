class Libdnet < Formula
  desc "Portable low-level networking library"
  homepage "https://github.com/ofalk/libdnet"
  url "https://github.com/ofalk/libdnet/archive/refs/tags/libdnet-1.18.3.tar.gz"
  sha256 "b5c730b607ffd304e14bf73b5472e7bc317d55d7c2a5c89e704ee141b4b645c6"
  license "BSD-3-Clause"
  compatibility_version 1

  livecheck do
    url :homepage
    regex(/^libdnet[._-]v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3df6eb130c64ec402511b760fef5c148d10b771ec99478f53994c8debfd95ccf"
  end

  depends_on "pkgconf" => :build

  def install
    system "./configure", "--disable-check", *std_configure_args
    system "make", "install"
  end

  test do
    system bin/"dnet-config", "--version"
  end
end
