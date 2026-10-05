class Peco < Formula
  desc "Simplistic interactive filtering tool"
  homepage "https://github.com/peco/peco"
  url "https://github.com/peco/peco/archive/refs/tags/v0.6.0.tar.gz"
  sha256 "480ba339c5b15ebb9eada276d5e25315ee5c36e878d86dcfc1ea17f54a27197a"
  license "MIT"
  head "https://github.com/peco/peco.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "92babeb91ebb46fa62a66fc502e303543c27be1c67b67dde096037036c21fc80"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    ldflags = "-X github.com/peco/peco.version=#{version}"
    system "go", "build", *std_go_args(ldflags:), "./cmd/peco"
  end

  test do
    system bin/"peco", "--version"

    ENV["TERM"] = "xterm"
    assert_match "homebrew", pipe_output("#{bin}/peco --select-1", "homebrew\n", 0)
  end
end
