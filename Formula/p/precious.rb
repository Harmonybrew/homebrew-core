class Precious < Formula
  desc "One code quality tool to rule them all"
  homepage "https://github.com/houseabsolute/precious"
  url "https://github.com/houseabsolute/precious/archive/refs/tags/v1.0.0.tar.gz"
  sha256 "2de1f5ed8d9013065577d51e6ec3762e6cb1db7aff20e0495f312416728e2e07"
  license any_of: ["Apache-2.0", "MIT"]
  head "https://github.com/houseabsolute/precious.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "eebcda21a6fef5e6fe6c409e69e5c6ff650c17c59f12219a1816b89bdf20c7c1"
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
    assert_match version.to_s, shell_output("#{bin}/precious --version")

    (testpath/"test.rs").write "fn main() {}\n"
    system bin/"precious", "config", "init", "--auto"
    assert_path_exists testpath/"precious.toml"
    assert_match "rustfmt", (testpath/"precious.toml").read
  end
end
