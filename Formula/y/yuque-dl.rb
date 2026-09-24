class YuqueDl < Formula
  desc "Knowledge base downloader for Yuque"
  homepage "https://github.com/gxr404/yuque-dl"
  url "https://registry.npmjs.org/yuque-dl/-/yuque-dl-1.0.87.tgz"
  sha256 "9427489b455e752f32faacc9b0a4b264a6bd373d4e01133d2c813f80e0544019"
  license "ISC"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "43f50c6e2b5128e7ee387aa52ac074985ffa2c1ddb0b3bc58b0114c80f374d31"
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")

    node_modules = libexec/"lib/node_modules/yuque-dl/node_modules"
    deuniversalize_machos node_modules/"fsevents/fsevents.node" if OS.mac?
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/yuque-dl --version")

    assert_match "Please enter a valid URL", shell_output("#{bin}/yuque-dl test 2>&1", 1)
  end
end
