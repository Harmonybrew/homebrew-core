class Grex < Formula
  desc "Command-line tool for generating regular expressions"
  homepage "https://pemistahl.github.io/grex-js/"
  url "https://github.com/pemistahl/grex/archive/refs/tags/v1.4.6.tar.gz"
  sha256 "2ab9cb4c3d921711f23ea33a9e60dc11e9eaab450b16d1f2247bea2276822433"
  license "Apache-2.0"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f27bffcc110ef78841478d2f410769257e6892a195df4cf03b377a35ce34bcd1"
  end

  depends_on "rust" => :build

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    output = shell_output("#{bin}/grex a b c")
    assert_match "^[a-c]$\n", output
  end
end
