class Karn < Formula
  desc "Manage multiple Git identities"
  homepage "https://github.com/prydonius/karn"
  url "https://github.com/prydonius/karn/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "96f10ff263468b9f91244edf16d8ea548c9d281cba9b2597eaf5270f9e6127e3"
  license "MIT"
  head "https://github.com/prydonius/karn.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e32ac94f5171c0ad707c4114bfeff74b4ebc3693f56c03bc80ede25df7b12890"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args, "./cmd/karn/karn.go"
  end

  test do
    (testpath/".karn.yml").write <<~YAML
      ---
      #{testpath}:
        name: Homebrew Test
        email: test@brew.sh
    YAML
    system "git", "init"
    system "git", "config", "user.name", "Test"
    system "git", "config", "user.email", "test@test.com"
    system "git", "config", "user.signingkey", "test"
    system bin/"karn", "update"
  end
end
