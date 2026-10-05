class Lightgbm < Formula
  desc "Fast, distributed, high performance gradient boosting framework"
  homepage "https://lightgbm.readthedocs.io/en/latest/"
  url "https://github.com/lightgbm-org/LightGBM.git",
      tag:      "v4.7.0",
      revision: "8f7036f03627054d5a54a6f965b13f4b9ff2cb63"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5fdc1f27974a9c9fb4e84e23942d1e2b721a043a48ccf50989c7d22634790ce5"
  end

  depends_on "cmake" => :build

  on_macos do
    depends_on "libomp"
  end

  def install
    system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
    pkgshare.install "examples"
  end

  test do
    cp_r (pkgshare/"examples/regression"), testpath
    cd "regression" do
      system bin/"lightgbm", "config=train.conf"
    end
  end
end
