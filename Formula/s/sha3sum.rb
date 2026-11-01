class Sha3sum < Formula
  desc "Keccak, SHA-3, SHAKE, and RawSHAKE checksum utilities"
  homepage "https://codeberg.org/maandree/sha3sum"
  url "https://codeberg.org/maandree/sha3sum/archive/1.2.5.tar.gz"
  sha256 "58778e4ec52dadf6d9b21a9665050458db56c67dd7167978bea2464eef354f13"
  license "ISC"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "339a5db3422cc2d4a4196c5b5487640516ca519872afd2eaa36af625b3fc850c"
  end

  depends_on "libkeccak"

  def install
    # GNU make builtin rules specify link flags in the wrong order
    # See https://codeberg.org/maandree/sha3sum/issues/2
    system "make", "--no-builtin-rules", "install", "PREFIX=#{prefix}"
    inreplace "test", "./", "#{bin}/"
    pkgshare.install "test"
  end

  test do
    cp_r pkgshare/"test", testpath
    system "./test"
  end
end
