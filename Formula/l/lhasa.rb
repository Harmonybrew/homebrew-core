class Lhasa < Formula
  desc "LHA implementation to decompress .lzh and .lzs archives"
  homepage "https://fragglet.github.io/lhasa/"
  url "https://github.com/fragglet/lhasa/archive/refs/tags/v0.6.0.tar.gz"
  sha256 "427c47527f11d157380d90e33c86535a3a0e8eb5c7e2cf0278bd6dbfe733fcee"
  license "ISC"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "27fce0101dc720d18eaf62ffd99b19f03949658cca7bd58ff6d0b2fa70d064da"
  end

  head do
    url "https://github.com/fragglet/lhasa.git", branch: "master"

    depends_on "autoconf" => :build unless OS.ohos?
    depends_on "automake" => :build unless OS.ohos?
    depends_on "libtool" => :build unless OS.ohos?
  end

  # OHOS builds from the GitHub source archive, which has no generated
  # `configure`, so the autotools are needed for stable builds too (upstream's
  # release tarball ships `configure` and only needs them for HEAD).
  depends_on "autoconf" => :build if OS.ohos?
  depends_on "automake" => :build if OS.ohos?
  depends_on "libtool" => :build if OS.ohos?
  depends_on "pkgconf" => :build

  def install
    if build.head? || OS.ohos?
      system "./autogen.sh", "--prefix=#{prefix}"
    else
      system "./configure", "--prefix=#{prefix}"
    end
    system "make", "install"
  end

  test do
    data = [
      %w[
        31002d6c68302d0400000004000000f59413532002836255050000865a060001666f6f0
        50050a4810700511400f5010000666f6f0a00
      ].join,
    ].pack("H*")

    pipe_output("#{bin}/lha x -", data)
    assert_equal "foo\n", (testpath/"foo").read
  end
end
