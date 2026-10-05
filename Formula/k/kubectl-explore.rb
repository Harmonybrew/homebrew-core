class KubectlExplore < Formula
  desc "Better kubectl explain with the fuzzy finder"
  homepage "https://github.com/keisku/kubectl-explore"
  url "https://github.com/keisku/kubectl-explore/archive/refs/tags/v0.14.1.tar.gz"
  sha256 "cf13b9a569d5fb3852e6d6d6844e3f4383e4dbddfd16187eccd05627a4c10e90"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0b7f3bac2d042a6b9b6690c248fce46aa7b1125089985adfe92c326430d14a67"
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
    assert_match "The connection to the server localhost:8080 was refused",
      shell_output("#{bin}/kubectl-explore pod 2>&1", 1)
  end
end
