class FoxgloveCli < Formula
  desc "Foxglove command-line tool"
  homepage "https://github.com/foxglove/foxglove-cli"
  url "https://github.com/foxglove/foxglove-cli/archive/refs/tags/v2.3.0.tar.gz"
  sha256 "e2f732f5620886fed9fc829cdac8f5b62dfe7a17fd8ac23e00e6025c81c3980f"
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
