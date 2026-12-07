class Rmpc < Formula
  desc "Terminal based Media Player Client with album art support"
  homepage "https://mierak.github.io/rmpc/"
  url "https://github.com/mierak/rmpc/archive/refs/tags/v0.12.0.tar.gz"
  sha256 "6e77b98b3e0f95b88d4eb51b3e952cd5f4497bf2dbdd4ea4c615aca7d3fc969c"
  license "BSD-3-Clause"
  head "https://github.com/mierak/rmpc.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a06a512fcfd3f18a13b5e6e750c64b4be4a09ea6c77879e682f9ba0cae780fef"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args(path: "rmpc")
  end

  test do
    assert_match(/#!\[enable/, shell_output("#{bin}/rmpc config"))
  end
end
