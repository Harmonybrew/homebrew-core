class Rulesync < Formula
  desc "Unified AI rules management CLI tool"
  homepage "https://github.com/dyoshikawa/rulesync"
  url "https://registry.npmjs.org/rulesync/-/rulesync-43.8.0.tgz"
  sha256 "203e6e8892192049078756737773ba83f44986c38ed08b08129dcb665d443097"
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
