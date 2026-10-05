class Vgt < Formula
  desc "Visualising Go Tests"
  homepage "https://threedots.tech/post/go-test-parallelism/"
  url "https://github.com/roblaszczak/vgt/archive/refs/tags/v1.0.1.tar.gz"
  sha256 "c442980c2205d45d527205fc9f832f4d27f4d3e8c815f471f428266f6fcf33c6"
  license "MIT"
  revision 1
  head "https://github.com/roblaszczak/vgt.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "9d3bc954dcf24ba5edeef153b305f12b803ed864c698ce10fd4447aa83158263"
  end

  depends_on "go"

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args
  end

  test do
    (testpath/"test.go").write <<~GO
      package test

      import "testing"

      func TestExample(t *testing.T) {
        t.Log("Hello from sample test")
      }
    GO

    output = pipe_output("#{bin}/vgt --print-html", "go test -json #{testpath}/sample_test.go", 0)
    assert_match "Test Results (0s 0 passed, 0 failed)", output
  end
end
