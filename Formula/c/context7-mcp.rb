class Context7Mcp < Formula
  desc "Up-to-date code documentation for LLMs and AI code editors"
  homepage "https://context7.com"
  url "https://registry.npmjs.org/@upstash/context7-mcp/-/context7-mcp-4.6.0.tgz"
  sha256 "20e9e401baa80ee5a9f9d77e5d6b5e5897fbaa89118b5db9003202396d19a988"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "741dbb23847668fac2b4fb2c7ebddf6d4ffebde5e50ed666c4dcbf8d3a5f9983"
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    json = <<~JSON
      {"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26"}}
      {"jsonrpc":"2.0","id":2,"method":"tools/list"}
    JSON
    output = pipe_output(bin/"context7-mcp", json, 0)
    assert_match "resolve-library-id", output
  end
end
