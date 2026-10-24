class Ndpi < Formula
  desc "Deep Packet Inspection (DPI) library"
  homepage "https://www.ntop.org/products/deep-packet-inspection/ndpi/"
  url "https://github.com/ntop/nDPI/archive/refs/tags/6.1-qubitowl.tar.gz"
  version "6.1-qubitowl"
  sha256 "b2d56b585d5f0196c104ed566e41945b19e9f968842e698daf6b462179b6c962"
  license "LGPL-3.0-or-later"
  compatibility_version 1
  head "https://github.com/ntop/nDPI.git", branch: "dev"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "36a19cb31979490ce5cbf53c0c5d4afcc6b8f9eef5e3e1569603accc9ec0ceb1"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build
  depends_on "pkgconf" => :build
  depends_on "json-c"

  uses_from_macos "libpcap"

  def install
    system "./autogen.sh"
    system "./configure", "--prefix=#{prefix}"
    system "make"
    system "make", "install"
  end

  test do
    system bin/"ndpiReader", "-i", test_fixtures("test.pcap")
  end
end
