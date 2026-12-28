class Tsshd < Formula
  desc "UDP-based SSH server with roaming support"
  homepage "https://trzsz.github.io/tsshd"
  url "https://github.com/trzsz/tsshd/archive/refs/tags/v0.1.12.tar.gz"
  sha256 "4d5d915a9ce834d0beff677e54b40a25a5743394f63567ee13fbe165d44a6383"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "35caafcf062d2acd1573e989aed18f65e3e3b78b602bf4b65a01bd94d28b6306"
  end

  depends_on "go" => :build

  # `test do` block binds a local port
  allow_network_access! :test

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args, "./cmd/tsshd"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/tsshd -v")

    assert_match "KCP", shell_output("#{bin}/tsshd --kcp")
    assert_match "TCP", shell_output("#{bin}/tsshd --tcp")
    assert_match "QUIC", shell_output("#{bin}/tsshd --mtu 1200")
  end
end
