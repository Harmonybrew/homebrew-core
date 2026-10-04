class Curlie < Formula
  desc "Power of curl, ease of use of httpie"
  homepage "https://rs.github.io/curlie/"
  url "https://github.com/rs/curlie/archive/refs/tags/v1.8.2.tar.gz"
  sha256 "846ca3c5f2cca60c15eaef24949cf49607f09bdd68cbe9d81a2a026e434fa715"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "69e1f10bc5d5ea92108ece46e792623963a753631c63f49b41b2334362dd1558"
  end

  depends_on "go" => :build

  uses_from_macos "curl"

  allow_network_access! :test

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args
  end

  test do
    assert_match "httpbin.org",
      shell_output("#{bin}/curlie -X GET httpbin.org/headers 2>&1")
  end
end
