class PipesSh < Formula
  desc "Animated pipes terminal screensaver"
  homepage "https://pipeseroni.github.io/"
  url "https://github.com/pipeseroni/pipes.sh/archive/refs/tags/v1.3.0.tar.gz"
  sha256 "532976dd8dc2d98330c45a8bcb6d7dc19e0b0e30bba8872dcce352361655a426"
  license "MIT"
  head "https://github.com/pipeseroni/pipes.sh.git", branch: "master"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f4365d49be658fc16f5c172e733afdc111ba0946a9c58679f3806048d78c4f96"
  end

  on_macos do
    depends_on "bash"
  end

  def install
    system "make", "install", "PREFIX=#{prefix}"
  end

  test do
    assert_equal version.to_s, shell_output("#{bin}/pipes.sh -v").strip.split[-1]
  end
end
