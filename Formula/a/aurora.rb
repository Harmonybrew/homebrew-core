class Aurora < Formula
  desc "Beanstalkd queue server console"
  homepage "https://xuri.me/aurora/"
  url "https://github.com/xuri/aurora/archive/refs/tags/2.2.tar.gz"
  sha256 "90ac08b7c960aa24ee0c8e60759e398ef205f5b48c2293dd81d9c2f17b24ca42"
  license "MIT"
  head "https://github.com/xuri/aurora.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2b4a3f6293c2d34f1774b4247573c3b891b84ef075fb4bbeb948f4433772f3ce"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/aurora -v")
  end
end
