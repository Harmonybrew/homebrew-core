class Diskwatch < Formula
  desc "Cross-platform disk diagnostics TUI"
  homepage "https://www.netwatchlabs.com/labs/diskwatch"
  url "https://github.com/matthart1983/diskwatch/archive/refs/tags/v0.7.2.tar.gz"
  sha256 "7990caf4e1279bf853d4e0a8e630dae6826c4282d9d9c598fb19c10f99a42877"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "72728bba98cdf546cd38bab77080938620307f1f61b5fd90e985175c869a8e4b"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match "Devices", shell_output("#{bin}/diskwatch --diag")
  end
end
