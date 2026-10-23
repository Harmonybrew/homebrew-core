class UnorderedDense < Formula
  desc "Hashmap and hashset based on robin-hood backward shift deletion"
  homepage "https://github.com/martinus/unordered_dense"
  url "https://github.com/martinus/unordered_dense/archive/refs/tags/v5.3.3.tar.gz"
  sha256 "862605ef21424c6c92881aac4cf8f09c3abd91c80588446c83892583228eca67"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "392ff3cb8eb0902068ee792e62a301562adb67cb4310b31ab34377464828b47f"
  end

  depends_on "cmake" => :build

  deny_network_access!

  def install
    system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
    pkgshare.install "example"
  end

  test do
    cp pkgshare/"example/main.cpp", testpath
    system ENV.cxx, "-std=c++17", "main.cpp", "-o", "test"
    system "./test"
  end
end
