class Context7Mcp < Formula
  desc "Up-to-date code documentation for LLMs and AI code editors"
  homepage "https://context7.com"
  url "https://registry.npmjs.org/@upstash/context7-mcp/-/context7-mcp-4.9.4.tgz"
  sha256 "6de32f5f631b17b687f7efde86e25ef0cd06493dafbb5d7ee244eca9134232df"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "980e634d07d46a626f0d31a6d1138de11cdd0cc4e04bad112bc4b670198dc3d3"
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
