class ForkCleaner < Formula
  desc "Cleans up old and inactive forks on your GitHub account"
  homepage "https://github.com/caarlos0/fork-cleaner"
  url "https://github.com/caarlos0/fork-cleaner/archive/refs/tags/v2.4.0.tar.gz"
  sha256 "28ded4826d8a36d25857b824bea1ae480c76029ff50e8d831f79e18c360ff032"
  license "MIT"
  head "https://github.com/caarlos0/fork-cleaner.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4201dd8b9c08cb0905faffa7402dec4ad2dfefd6c6a433c813ba2ffef19581c0"
  end

  deprecate! date: "2026-07-16", because: :repo_archived
  disable! date: "2027-01-16", because: :repo_archived

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args(ldflags: "-X main.version=#{version}"), "./cmd/fork-cleaner"
  end

  test do
    output = shell_output("#{bin}/fork-cleaner 2>&1", 1)
    assert_match "missing github token", output
  end
end
