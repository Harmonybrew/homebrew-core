class Cig < Formula
  desc "CLI app for checking the state of your git repositories"
  homepage "https://github.com/stevenjack/cig"
  url "https://github.com/stevenjack/cig/archive/refs/tags/v0.1.5.tar.gz"
  sha256 "545a4a8894e73c4152e0dcf5515239709537e0192629dc56257fe7cfc995da24"
  license "MIT"
  head "https://github.com/stevenjack/cig.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7f7ea2a786ec5b5c1d30759c7c4106d9a1bce5e59a824610c294ecc606e6960d"
  end

  # Last release on 2015-07-19. Needs patches from closed PR to build on maintained Go
  deprecate! date: "2026-07-10", because: :unmaintained
  disable! date: "2027-07-10", because: :unmaintained

  depends_on "go" => :build

  # Patch to remove godep dependency.
  patch do
    url "https://github.com/stevenjack/cig/compare/2d834ee..f0e78f0.patch?full_index"
    sha256 "3aa14ecfa057ec6aba08d6be3ea0015d9df550b4ede1c3d4eb76bdc441a59a47"
    type :unofficial
    resolves "https://github.com/stevenjack/cig/pull/44"
  end

  def install
    system "go", "build", *std_go_args
  end

  test do
    repo_path = "#{testpath}/test"
    system "git", "init", "--bare", repo_path
    (testpath/".cig.yaml").write <<~YAML
      test_project: #{repo_path}
    YAML
    system bin/"cig", "--cp=#{testpath}"
  end
end
