class WireguardGo < Formula
  desc "Userspace Go implementation of WireGuard"
  homepage "https://www.wireguard.com/"
  # Using git checkout as snapshot archives have previously changed from server updates
  # https://github.com/Homebrew/homebrew-core/pull/290649#issuecomment-5654421778
  url "https://git.zx2c4.com/wireguard-go.git",
      tag:      "0.0.20250522",
      revision: "f333402bd9cbe0f3eeb02507bd14e23d7d639280"
  license "MIT"
  head "https://git.zx2c4.com/wireguard-go.git", branch: "master"

  livecheck do
    url :head
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "070ffc30ebb3d7c9fb6eb67ae724baee7f2f1d2bd1562bbdbe9bc75d4579d8ae"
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
    expected = OS.mac? ? "name must be utun" : "Running wireguard-go is not required"
    assert_match expected, shell_output("#{bin}/wireguard-go -f notrealutun 2>&1", 1)
  end
end
