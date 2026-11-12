class AgentBrowser < Formula
  desc "Browser automation CLI for AI agents"
  homepage "https://agent-browser.dev/"
  url "https://github.com/vercel-labs/agent-browser/archive/refs/tags/v0.42.0.tar.gz"
  sha256 "f2533ef11197a88300efac00e8cc76b8efbeefd1e0532dfabcd50dcf37000e8c"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4ae70bc363d7975da16924fb9b8f5ded2456f3dd5d61aa42ffa1027c7a32179d"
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
