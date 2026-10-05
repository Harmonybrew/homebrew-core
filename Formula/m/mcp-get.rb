class McpGet < Formula
  desc "CLI for discovering, installing, and managing MCP servers"
  homepage "https://github.com/michaellatman/mcp-get"
  url "https://registry.npmjs.org/@michaellatman/mcp-get/-/mcp-get-1.0.116.tgz"
  sha256 "9b1c5ab321d15bcf10cb1e27aacd55e428fd7f1fd4c4b3483dcddc4417389ce4"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "eb31481225db29880b7a4cf0f26ec03cc7d7eb708aa7ac6f4d7f883fa2825ff8"
  end

  deprecate! date: "2026-07-08", because: :repo_archived, replacement_formula: "smithery-cli"
  disable! date: "2026-07-08", because: :repo_archived, replacement_formula: "smithery-cli"

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    assert_match "No MCP servers are currently installed", shell_output("#{bin}/mcp-get installed")
  end
end
