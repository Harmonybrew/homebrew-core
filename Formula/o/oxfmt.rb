class Oxfmt < Formula
  desc "High-performance formatting tool for JavaScript and TypeScript"
  homepage "https://oxc.rs/"
  url "https://registry.npmjs.org/oxfmt/-/oxfmt-0.71.0.tgz"
  sha256 "a3e06c3f9895f63476301d10c2f4eb950b3303e569af2b31760829438354f546"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "23cabfc9d5b64068de83c11e6392c5d97ce0ede0ef9dfc6db4a6a26df96fa0be"
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    (testpath/"test.js").write("const arr = [1,2];")
    system bin/"oxfmt", "test.js"
    assert_equal "const arr = [1, 2];\n", (testpath/"test.js").read
  end
end
