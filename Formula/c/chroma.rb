class Chroma < Formula
  desc "General purpose syntax highlighter in pure Go"
  homepage "https://github.com/alecthomas/chroma"
  url "https://github.com/alecthomas/chroma/archive/refs/tags/v3.1.0.tar.gz"
  sha256 "db9377124fb47de9b57335ad754012c8a589a9959dff0e1e7f4853433d4798c0"
  license "MIT"
  head "https://github.com/alecthomas/chroma.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "26735d8f0f2e1ad3a745ef1ee99e9eeeff1ffa8c15b4eb8f0545b86db18fabb2"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download", "-C", "cmd/chroma"
  end

  def install
    cd "cmd/chroma" do
      system "go", "build", *std_go_args
    end
  end

  test do
    json_output = JSON.parse(shell_output("#{bin}/chroma --json #{test_fixtures("test.diff")}"))
    assert_equal "GenericHeading", json_output[0]["type"]
  end
end
