class Geographiclib < Formula
  desc "C++ geography library"
  homepage "https://geographiclib.sourceforge.io/"
  url "https://github.com/geographiclib/geographiclib/archive/refs/tags/r2.8.tar.gz"
  sha256 "e80ecbc81e5f1b131501c85083ecad60e0bf214069846bb0922d29036a2a405a"
  license "MIT"
  head "https://github.com/geographiclib/geographiclib.git", branch: "main"

  livecheck do
    url :stable
    regex(/^r(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "077be332beb77812056a701ef3d52f420e1561d08361b8d135a769c897f04e54"
  end

  depends_on "cmake" => :build

  deny_network_access!

  def install
    args = ["-DEXAMPLEDIR="]
    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    system bin/"GeoConvert", "-p", "-3", "-m", "--input-string", "33.3 44.4"
  end
end
