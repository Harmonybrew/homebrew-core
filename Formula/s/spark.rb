class Spark < Formula
  desc "Sparklines for the shell"
  homepage "https://zachholman.com/spark/"
  url "https://github.com/holman/spark/archive/refs/tags/v1.0.2.tar.gz"
  sha256 "d82aaa9eabe5f04cb87b08ed3116b56a8ab6f0394ca28fdb02f5165639a39cb8"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c15a04f02779d561baafb487d448982d1b84da4891402e845f534079ecd7dc41"
  end

  def install
    bin.install "spark"
  end

  test do
    system bin/"spark"
  end
end
