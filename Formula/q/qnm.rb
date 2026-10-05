class Qnm < Formula
  desc "CLI for querying the node_modules directory"
  homepage "https://github.com/ranyitz/qnm"
  url "https://registry.npmjs.org/qnm/-/qnm-2.10.4.tgz"
  sha256 "205044b4bbc4637917ac55f936c17b2763e622040cfa84acb1a0289b50b21098"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "fa5dc0d3bd8b9f6f7255dfdcfc76735a5f17814d8f8693c84904037e5192e8bf"
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/qnm --version")

    (testpath/"package.json").write <<~JSON
      {
        "name": "test",
        "version": "0.0.1",
        "dependencies": {
          "lodash": "^4.17.21"
        }
      }
    JSON

    # Simulate a node_modules directory with lodash to avoid `npm install`
    (testpath/"node_modules/lodash/package.json").write <<~JSON
      {
        "name": "lodash",
        "version": "4.17.21"
      }
    JSON

    # Disable remote fetch with `--no-remote`
    output = shell_output("#{bin}/qnm --no-remote lodash")
    assert_match "lodash", output
  end
end
