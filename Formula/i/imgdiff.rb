class Imgdiff < Formula
  desc "Pixel-by-pixel image difference tool"
  homepage "https://github.com/n7olkachev/imgdiff"
  url "https://github.com/n7olkachev/imgdiff/archive/refs/tags/v1.0.2.tar.gz"
  sha256 "e057fffbf9960caf90d69387d6bc52e4c59637d75b6ee19cbc40d8a3238877e4"
  license "MIT"
  head "https://github.com/n7olkachev/imgdiff.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7611f69e710557086d67d3fdc2146cb8684ea842d7b2ef7313161b55fac13c3e"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args, "./cmd"
  end

  test do
    test_image = test_fixtures("test.png")
    output = shell_output("#{bin}/imgdiff #{test_image} #{test_image}")
    assert_match "Images are equal", output
  end
end
