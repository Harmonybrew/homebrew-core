class Dylibbundler < Formula
  desc "Utility to bundle libraries into executables for macOS"
  homepage "https://github.com/auriamg/macdylibbundler"
  url "https://github.com/auriamg/macdylibbundler/archive/refs/tags/1.0.5.tar.gz"
  sha256 "13384ebe7ca841ec392ac49dc5e50b1470190466623fa0e5cd30f1c634858530"
  license "MIT"
  head "https://github.com/auriamg/macdylibbundler.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1c3a8fd95b8b620c54e0caadce2daddefa558a978ba2d10abae16ce9315dc04f"
  end

  deny_network_access!

  def install
    system "make"
    bin.install "dylibbundler"
  end

  test do
    system bin/"dylibbundler", "-h"
  end
end
