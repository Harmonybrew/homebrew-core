class LeetcodeCli < Formula
  desc "May the code be with you"
  homepage "https://github.com/clearloop/leetcode-cli"
  url "https://github.com/clearloop/leetcode-cli/archive/refs/tags/v0.5.6.tar.gz"
  sha256 "1b60013476f00e8a9ebc9ffc15837880d7a1bf582a2430922d9b70bcecc9977f"
  license "MIT"
  head "https://github.com/clearloop/leetcode-cli.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "845d43cfd4565dfc9e301dda211a37abcaf69553671caad4d8e10d0120c5a657"
  end

  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on "openssl@4"

  uses_from_macos "sqlite"

  # The test downloads the problem list from LeetCode.
  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Ensure that the `openssl` crate picks up the intended library.
    ENV["OPENSSL_DIR"] = formula_opt_prefix("openssl@4")

    system "cargo", "install", *std_cargo_args

    generate_completions_from_executable(bin/"leetcode", "completions")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/leetcode --version")
    output = shell_output("#{bin}/leetcode list 2>&1", 1)
    assert_match "[INFO  leetcode_cli::config] Generate root dir", output
    assert_match "No LeetCode cookies found", output
  end
end
