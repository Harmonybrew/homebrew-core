class Rulesync < Formula
  desc "Unified AI rules management CLI tool"
  homepage "https://github.com/dyoshikawa/rulesync"
  url "https://registry.npmjs.org/rulesync/-/rulesync-52.0.0.tgz"
  sha256 "2f4392868a568b68abc651f65f7f85b62f85d6442a0ad78916ca812508b01108"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "68d04c239c1176a75114f337d47e9d3af23d141ddc54bdf38c7439812db6a234"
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
