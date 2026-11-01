class AgentBrowser < Formula
  desc "Browser automation CLI for AI agents"
  homepage "https://agent-browser.dev/"
  url "https://github.com/vercel-labs/agent-browser/archive/refs/tags/v0.41.0.tar.gz"
  sha256 "20b13ab1f5e260f182291200f1e0945202160677f290b2b2fc2626a5f520352e"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4b33c876c570db97d07c091f954c15dfdcc37edaddee3b3ebfa243517f9cb91c"
  end

  if OS.ohos?
    # OHOS Node reports "openharmony" as process.platform. Teach the bundled
    # launcher to resolve the native binary built by `npm run build:native`.
    patch do
      file "Patches/agent-browser/0001-ohos-launcher.patch"
    end
  end

  depends_on "rust" => :build
  depends_on "node"

  deny_network_access! [:postinstall, :test]

  def install
    system "npm", "run", "build:native"
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  def caveats
    <<~EOS
      To complete the installation, run:
        agent-browser install
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/agent-browser --version")

    # Verify session list subcommand works without a browser daemon
    assert_match "No active sessions", shell_output("#{bin}/agent-browser session list")

    # Verify CLI validates commands and rejects unknown ones
    output = shell_output("#{bin}/agent-browser nonexistentcommand 2>&1", 1)
    assert_match "Unknown command", output
  end
end
