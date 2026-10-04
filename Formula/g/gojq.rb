class Gojq < Formula
  desc "Pure Go implementation of jq"
  homepage "https://github.com/itchyny/gojq"
  url "https://github.com/itchyny/gojq.git",
      tag:      "v0.12.19",
      revision: "b7ebffbfc038677520df0bae4c8c2d877f88ffea"
  license "MIT"
  head "https://github.com/itchyny/gojq.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "fbd135b4d7ec2620d4d592a43f58f2c9211ee1d01609238ed7c2601901aec6fd"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    revision = Utils.git_short_head
    ldflags = %W[-X github.com/itchyny/gojq/cli.revision=#{revision}]
    system "go", "build", *std_go_args(ldflags:), "./cmd/gojq"
    zsh_completion.install "_gojq"
  end

  test do
    assert_equal "2\n", pipe_output("#{bin}/gojq .bar", '{"foo":1, "bar":2}')
  end
end
