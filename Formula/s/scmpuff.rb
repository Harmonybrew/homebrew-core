class Scmpuff < Formula
  desc "Numeric file selection shortcuts for common git commands"
  homepage "https://github.com/mroth/scmpuff"
  url "https://github.com/mroth/scmpuff/archive/refs/tags/v0.7.0.tar.gz"
  sha256 "dbff8913217f6ec0915671057933eacd692e7810bf64ded25bba63e98240b789"
  license "MIT"
  head "https://github.com/mroth/scmpuff.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c02743dccf0da7ce69a592747969e40d5c19c7bbf715c14d2700ab52800257e3"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(ldflags: :goreleaser)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/scmpuff --version 2>&1")

    ENV["e1"] = "abc"
    assert_equal "abc", shell_output("#{bin}/scmpuff expand 1").strip
  end
end
