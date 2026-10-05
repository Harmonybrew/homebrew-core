class Minica < Formula
  desc "Small, simple certificate authority"
  homepage "https://github.com/jsha/minica"
  url "https://github.com/jsha/minica/archive/refs/tags/v1.1.0.tar.gz"
  sha256 "4f56ea73d2a943656f8a5b533e554b435bc10f56c12d0b53836e84a96b513bf7"
  license "MIT"
  head "https://github.com/jsha/minica.git", branch: "master"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "72540b84a75af1e03a8c95668ce2fb5f15cf3cc8ce16a6d26eee6c3205eaf0cb"
  end

  depends_on "go" => :build

  deny_network_access!

  def install
    system "go", "build", *std_go_args
  end

  test do
    system bin/"minica", "--domains", "foo.com"
    assert_path_exists testpath/"minica.pem"
  end
end
