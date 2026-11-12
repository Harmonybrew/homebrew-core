class ClaudeCodeTemplates < Formula
  desc "CLI tool for configuring and monitoring Claude Code"
  homepage "https://www.aitmpl.com/agents"
  url "https://registry.npmjs.org/claude-code-templates/-/claude-code-templates-1.33.1.tgz"
  sha256 "7ffbfde312c78f7efeec5e4596d625b3bb1e52f20f355d95dffd6552036a3a41"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "30729729af6a442e8f48b98ce536f9cc32a4c4032b8fbf57c1259ac32877c1e0"
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args(ignore_scripts: false)
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/claude-code-templates --version")

    output = shell_output("#{bin}/claude-code-templates --command testing/generate-tests --yes")
    assert_match "Installed 1 of 1", output
    assert_path_exists testpath/".claude/commands/generate-tests.md"
  end
end
