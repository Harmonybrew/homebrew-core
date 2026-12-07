class Haraka < Formula
  desc "Fast, highly extensible, and event driven SMTP server"
  homepage "https://haraka.github.io/"
  url "https://registry.npmjs.org/Haraka/-/Haraka-3.5.1.tgz"
  sha256 "3e5c44b524b1586e7d4cdd69a85a4edb1dd97ed7ff2a827108d757ccc93ba027"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "865c4744f3d2be215a80cf46ffdf086badfb6e01e89e0e91c6604a5ca9e085bf"
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/haraka --version")

    system bin/"haraka", "--install", testpath/"config"
    assert_path_exists testpath/"config/README"

    output = shell_output("#{bin}/haraka --list")
    assert_match "plugins/auth", output
  end
end
