class Ducker < Formula
  desc "Slightly quackers Docker TUI based on k9s"
  homepage "https://ducker.soane.io"
  url "https://github.com/robertpsoane/ducker/archive/refs/tags/v0.6.5.tar.gz"
  sha256 "f40b405f6bad7483a93b71a8c8fdafa35d50e667e4e0c0ee2fbbb592dcc0a438"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b3398c878b8f0580e65ffaad6e7e347ad405ef56a32d1cb0eb3ab51c96d1740f"
  end

  depends_on "rust" => :build

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    system bin/"ducker", "--export-default-config"
    assert_match "prompt", (testpath/".config/ducker/config.yaml").read

    assert_match "ducker #{version}", shell_output("#{bin}/ducker --version")
  end
end
