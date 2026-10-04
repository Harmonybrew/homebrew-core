class Ggh < Formula
  desc "Recall your SSH sessions"
  homepage "https://github.com/byawitz/ggh"
  url "https://github.com/byawitz/ggh/archive/refs/tags/v0.1.5.tar.gz"
  sha256 "1adf81aec62040233154843dd18cf575c9485a10d4f46c475708474536422b1b"
  license "Apache-2.0"
  head "https://github.com/byawitz/ggh.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f6dfcf22b7f6b89abafd6bc32230a2a5103fbad389099b440c666ae1bd898a12"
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
    assert_match "No history found.", shell_output(bin/"ggh").chomp
    assert_match "No config found.", shell_output("#{bin}/ggh -").chomp
  end
end
