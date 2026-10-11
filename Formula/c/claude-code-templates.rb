class ClaudeCodeTemplates < Formula
  desc "CLI tool for configuring and monitoring Claude Code"
  homepage "https://www.aitmpl.com/agents"
  url "https://registry.npmjs.org/claude-code-templates/-/claude-code-templates-1.30.0.tgz"
  sha256 "46a920e5380ac2e871df4c8c6d121330ddc22c2c3ec483f158c78462f1d58510"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "edfa5da21aca1b6012c8af20fb35acd0cf5ff859849818e417d61c7272f03f99"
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
