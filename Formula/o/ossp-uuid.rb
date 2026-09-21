class OsspUuid < Formula
  desc "ISO-C API and CLI for generating UUIDs"
  homepage "http://www.ossp.org/pkg/lib/uuid/"
  url "https://deb.debian.org/debian/pool/main/o/ossp-uuid/ossp-uuid_1.6.6.orig.tar.gz"
  sha256 "f807d37d2bf8c668275ac300d7b22f273339edc67887b411f0f55a824fbe8f08"
  license "BSD-1-Clause"

  livecheck do
    url "https://deb.debian.org/debian/pool/main/o/ossp-uuid/"
    regex(/href=["']?ossp-uuid[._-]v?(\d+(?:\.\d+)+)\.orig\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "63063e591d0a2de2b90d3039919ca52f21d9d26a1a4e4edfe2957e9794e13b0c"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build
  depends_on "pkgconf" => :build
  depends_on "libmd"

  on_linux do
    conflicts_with "util-linux", because: "both install `uuid.3` file"
  end

  def install
    # 1.6.6 is a modernized upstream release that no longer ships a generated
    # configure script, so bootstrap the autotools build system first.
    system "autoreconf", "--force", "--install", "--verbose"

    args = %W[
      --includedir=#{include}/ossp
      --without-perl
    ]
    # Help old config scripts identify arm64 linux
    args << "--build=aarch64-unknown-linux-gnu" if OS.linux? && Hardware::CPU.arm? && Hardware::CPU.is_64_bit?

    system "./configure", *args, *std_configure_args
    system "make"
    system "make", "install"
  end

  test do
    system bin/"uuid-config", "--version"
  end
end
