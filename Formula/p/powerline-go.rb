class PowerlineGo < Formula
  desc "Beautiful and useful low-latency prompt for your shell"
  homepage "https://github.com/justjanne/powerline-go"
  url "https://github.com/justjanne/powerline-go/archive/refs/tags/v1.26.tar.gz"
  sha256 "65aa911d50f3695b37da92a53ed417b6cf263a9e4091552b77921a6057dbb320"
  license "GPL-3.0-or-later"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b05f235bfc4f5e93b4c2dad043fa0f5a90a73c6d901847cfe4d928ba9bbb0069"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args
  end

  test do
    system bin/"powerline-go"
  end
end
