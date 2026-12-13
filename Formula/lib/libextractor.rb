class Libextractor < Formula
  desc "Library to extract meta data from files"
  homepage "https://www.gnu.org/software/libextractor/"
  url "https://ftpmirror.gnu.org/libextractor/libextractor-1.21.tar.gz"
  mirror "https://ftp.gnu.org/gnu/libextractor/libextractor-1.21.tar.gz"
  sha256 "f409b721c4116d97bc3934ffb7042ffd3d86c20197ab425d3a0de1911093722b"
  license "GPL-3.0-or-later"
  compatibility_version 1

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b95f5a4247c6233b5d5a2af0fc15121f23c4ecf9fe25721b10751b9896fe6d11"
  end

  depends_on "pkgconf" => :build
  depends_on "libtool"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  conflicts_with "csound", because: "both install `extract` binaries"

  deny_network_access!

  def install
    ENV.deparallelize

    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  test do
    fixture = test_fixtures("test.png")
    assert_match "Keywords for file", shell_output("#{bin}/extract #{fixture}")
  end
end
