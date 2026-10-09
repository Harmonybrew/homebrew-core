class WxCli < Formula
  desc "WeChat 4.x local data CLI with daemon architecture"
  homepage "https://github.com/jackwener/wx-cli"
  url "https://github.com/jackwener/wx-cli/archive/refs/tags/v0.3.0.tar.gz"
  # The upstream repository was removed by a DMCA takedown (HTTP 451).
  # Mirror a byte-identical copy (same SHA-256) so the formula remains fetchable.
  mirror "https://github.com/Steady775/wx-cli/archive/refs/tags/v0.3.0.tar.gz"
  sha256 "de8ed8208d8b0af7c2fb93414f35f9816cbafdf654cb969f93bd374a87c8fe35"
  license "Apache-2.0"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "329313a0fa5a4e2e0cfd9d846cb070a0df173461b6343b74ce24a5177678247d"
  end

  # "Repository unavailable due to DMCA takedown."
  deprecate! date: "2026-07-17", because: :does_not_build
  disable! date: "2026-10-17", because: :does_not_build

  depends_on "rust" => :build

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/wx --version")
    assert_match "wx-daemon", shell_output("#{bin}/wx daemon status")
  end
end
