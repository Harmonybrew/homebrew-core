class Gx < Formula
  desc "Language-agnostic, universal package manager"
  homepage "https://github.com/whyrusleeping/gx"
  url "https://github.com/whyrusleeping/gx/archive/refs/tags/v0.14.3.tar.gz"
  sha256 "2c0b90ddfd3152863f815c35b37e94d027216c6ba1c6653a94b722bf6e2b015d"
  license "MIT"
  head "https://github.com/whyrusleeping/gx.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5ecd5439be332911412599726c5cd2ff904b0cdfe73e8f86f483983d5678033a"
  end

  # project is no longer maintained as people should be
  # expected to use go modules to manage dependencies
  # also see upstream discussion on this, https://github.com/whyrusleeping/gx/issues/247
  deprecate! date: "2024-12-07", because: :unmaintained
  disable! date: "2025-12-07", because: :unmaintained

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args
  end

  test do
    assert_match "ERROR: no package found in this directory or any above", shell_output("#{bin}/gx deps", 1)
  end
end
