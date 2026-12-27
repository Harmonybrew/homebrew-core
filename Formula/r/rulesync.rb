class Rulesync < Formula
  desc "Unified AI rules management CLI tool"
  homepage "https://github.com/dyoshikawa/rulesync"
  url "https://registry.npmjs.org/rulesync/-/rulesync-56.0.0.tgz"
  sha256 "bc7a7d7546e5f942b74adb8fe4fbbccb23ddf9ecb74cc913eb301b3444183c51"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "abf2c14f48a438a725a3d76bfda3021dadbd1bf386dbdb5016915c5925ae6b07"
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
