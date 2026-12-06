class Haraka < Formula
  desc "Fast, highly extensible, and event driven SMTP server"
  homepage "https://haraka.github.io/"
  url "https://registry.npmjs.org/Haraka/-/Haraka-3.5.0.tgz"
  sha256 "b2da4bc1cdc62f3a3e7d4199efb1eed6cb3697e4d326e180768b0e0798a8be87"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "21d8e7deef22f8d286a7c20756cb45b929cf1eac592e1dd34fce0e00f2c2bdb6"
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
