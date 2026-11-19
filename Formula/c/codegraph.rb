class Codegraph < Formula
  desc "Pre-indexed code knowledge graph for AI coding agents — 100% local"
  homepage "https://github.com/colbymchenry/codegraph"
  url "https://github.com/colbymchenry/codegraph/archive/refs/tags/v1.6.3.tar.gz"
  sha256 "368bccdb29f1e2c71e22e0492788b37b75bbf44e8f3767c70c4c6f5b25355d6e"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4bb19ae83e4b6c54295d1ddb26d7f2a4813c06273d127e022b330e618c0dd320"
  end

  depends_on "rust" => :build
  depends_on "node@24"

  def install
    system "npm", "install", *std_npm_args(prefix: false)
    system "npm", "run", "build"

    cd "codegraph-kernel" do
      system "cargo", "build", "--release", "--lib", "--locked"
      mkdir_p "prebuilds/openharmony-arm64"
      cp "target/release/libcodegraph_kernel.so", "prebuilds/openharmony-arm64/codegraph-kernel.node"
    end

    libexec.install "dist"
    libexec.install "node_modules"
    libexec.install "package.json"
    (libexec/"kernel").install "codegraph-kernel/prebuilds/openharmony-arm64/codegraph-kernel.node"

    # CODEGRAPH_KERNEL_PATH bypasses the loader's platform path search
    # (process.platform is 'openharmony', not 'linux'); --liftoff-only avoids a
    # V8 turboshaft WASM OOM with tree-sitter grammars.
    (bin/"codegraph").write_env_script(
      formula_opt_bin("node@24")/"node",
      ["--liftoff-only", "--disable-warning=ExperimentalWarning", opt_libexec/"dist/bin/codegraph.js"],
      "CODEGRAPH_KERNEL_PATH" => opt_libexec/"kernel/codegraph-kernel.node",
    )
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/codegraph --version 2>&1")
  end
end
