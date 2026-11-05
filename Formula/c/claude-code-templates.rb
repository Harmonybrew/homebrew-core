class ClaudeCodeTemplates < Formula
  desc "CLI tool for configuring and monitoring Claude Code"
  homepage "https://www.aitmpl.com/agents"
  url "https://registry.npmjs.org/claude-code-templates/-/claude-code-templates-1.32.1.tgz"
  sha256 "7b7d42d23bae1382e3f1b305ff89c24da32f901827a1e84075b07c40a66d624b"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "30729729af6a442e8f48b98ce536f9cc32a4c4032b8fbf57c1259ac32877c1e0"
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args(ignore_scripts: false)
    bin.install_symlink libexec.glob("bin/*")

    # Remove pre-built binaries which were source-built via script.
    # "bufferutil" is an optional peer dependency of "ws" and is no longer
    # installed since 1.29.6, so only remove the prebuilds when it exists.
    prebuilds = libexec/"lib/node_modules/claude-code-templates/node_modules/bufferutil/prebuilds"
    rm_r(prebuilds) if prebuilds.exist?
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/cct --version")

    output = shell_output("#{bin}/cct --command testing/generate-tests --yes")
    assert_match "Installed 1 of 1", output
    assert_path_exists testpath/".claude/commands/generate-tests.md"
  end
end
