class Rulesync < Formula
  desc "Unified AI rules management CLI tool"
  homepage "https://github.com/dyoshikawa/rulesync"
  url "https://registry.npmjs.org/rulesync/-/rulesync-43.9.1.tgz"
  sha256 "e4748286d2c6a3126df92fbeba26d3b0450c9cbcb3d3670334f5f9eaba5bac80"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "57d2d4b8f09adeb4a38b2faa44050cce5628da800963ff82b5fd4ecdeb6444a5"
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/rulesync --version")

    output = shell_output("#{bin}/rulesync init")
    assert_match "rulesync initialized successfully", output
    assert_match "Project overview and general development guidelines", (testpath/".rulesync/rules/overview.md").read
  end
end
