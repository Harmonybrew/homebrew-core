class FoxgloveCli < Formula
  desc "Foxglove command-line tool"
  homepage "https://github.com/foxglove/foxglove-cli"
  url "https://github.com/foxglove/foxglove-cli/archive/refs/tags/v2.2.0.tar.gz"
  sha256 "2c6295a593ba1714e9e75ba3c48820fb526e951ce63d64ec4d0de0ce6f45122f"
  license "MIT"
  head "https://github.com/foxglove/foxglove-cli.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0917605afd015f4f6c9cbd7210fa1bb6570e4b0deca870eafeb6e08a86915036"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    cd "rust" do
      system "cargo", "fetch", *std_cargo_fetch_args
    end
  end

  def install
    ENV["FOXGLOVE_VERSION"] = version.to_s
    cd "rust" do
      system "cargo", "install", *std_cargo_args
    end
    mv bin/"foxglove-rust", bin/"foxglove"
  end

  test do
    assert_match "Not signed in", shell_output("#{bin}/foxglove auth info 2>&1", 1)
    system bin/"foxglove", "auth", "configure-api-key", "--api-key", "foobar"
    assert_match "bearer_token: foobar", (testpath/".foxgloverc").read
    assert_match version.to_s, shell_output("#{bin}/foxglove version")
  end
end
