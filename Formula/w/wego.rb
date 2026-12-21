class Wego < Formula
  desc "Weather app for the terminal"
  homepage "https://github.com/schachmat/wego"
  url "https://github.com/schachmat/wego/archive/refs/tags/3.0.tar.gz"
  sha256 "611e01bbcf3688db526e36aec54965ac9af610c279f3741a8df379c4730ea0ce"
  license "ISC"
  head "https://github.com/schachmat/wego.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2b1dc7a39f00607bc6102db32ce2abcbd6a67885894e658b3576f3de1777f810"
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
    ENV["WEGORC"] = testpath/".wegorc"
    assert_match(/no .*API key specified./, shell_output("#{bin}/wego 2>&1", 1))
  end
end
