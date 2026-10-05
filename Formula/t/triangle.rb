class Triangle < Formula
  desc "Convert images to computer generated art using Delaunay triangulation"
  homepage "https://github.com/esimov/triangle"
  url "https://github.com/esimov/triangle/archive/refs/tags/v2.0.0.tar.gz"
  sha256 "071ba2a39b62e7914a233af74e7935ddb7a875bc2a5f193cd43862da65b1c516"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "79e99a3d448ed39e22a834fc70902b929979855d5c80bcf1c41fe0edf52df295"
  end

  depends_on "go" => :build

  deny_network_access!

  def install
    system "go", "build", "-mod=vendor", *std_go_args, "./cmd/triangle"
  end

  test do
    system bin/"triangle", "-in", test_fixtures("test.png"), "-out", "out.png"
    assert_path_exists testpath/"out.png"
  end
end
