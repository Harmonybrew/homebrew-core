class GithubRelease < Formula
  desc "Create and edit releases on Github (and upload artifacts)"
  homepage "https://github.com/github-release/github-release"
  url "https://github.com/github-release/github-release/archive/refs/tags/v0.11.0.tar.gz"
  sha256 "6e6d3d77ce7d6acf6c4e4e0e005c71641ba7c2eb67d9f1f2e2cf2cc5f5c68086"
  license "MIT"
  head "https://github.com/github-release/github-release.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4a62c8cde65b52c6b4134d1318fbcc470999039a61f5921161ed7a2097e60031"
  end

  depends_on "go" => :build

  allow_network_access! :test

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args
  end

  test do
    assert_match "github-release v#{version}", shell_output("#{bin}/github-release --version")

    system bin/"github-release", "info", "--user", "github-release",
                                         "--repo", "github-release",
                                         "--tag",  "v#{version}"
  end
end
