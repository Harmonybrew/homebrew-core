class Lerna < Formula
  desc "Tool for managing JavaScript projects with multiple packages"
  homepage "https://lerna.js.org"
  url "https://registry.npmjs.org/lerna/-/lerna-10.1.3.tgz"
  sha256 "2ab0a784ddb4f70b2d8f4c1901fd564b3c3c5c3f872588a8a3c2fe3ad1dcd6d3"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "742614fb8bf31c5790cbb2b347dc5dd4b1830c22ea8a4163f5b87bb74143bba1"
  end

  depends_on "node"

  def install
    if OS.ohos?
      # Pin nx to 23.1.1: nx 23.2.x+ (resolved by lerna's ">=23.1.0 < 25.0.0"
      # range) hangs the CLI after init completes (WASM worker lifecycle
      # regression), breaking brew test with a timeout. 23.1.1 is the version
      # the official 2026-08-21 CI build (harmonybrew-ci-17302) installed and
      # passed with.
      inreplace "package.json", '"@nx/devkit": ">=23.1.0 < 25.0.0"', '"@nx/devkit": "23.1.1"'
      inreplace "package.json", '"nx": ">=23.1.0 < 25.0.0"', '"nx": "23.1.1"'
    end

    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")

    if OS.ohos?
      # OpenHarmony: open('/') returns EACCES on this platform, which breaks
      # uvwasi_init in the WASI fallback loader bundled with nx (lerna's task
      # orchestrator). Patch the preopen root to the deepest accessible
      # ancestor of cwd so the WASM fallback works on OpenHarmony.
      # NOTE: locate nx dynamically since the pin above may cause npm to
      # hoist it to the top-level node_modules instead of nesting it.
      nx_native = Dir[libexec/"lib/node_modules/**/nx/dist/src/native"].first
      odie "Could not find the nx WASI loader under #{libexec}!" if nx_native.nil?

      patch_dir = File.expand_path("../../Patches/lerna", __dir__)
      system "patch", "-p1", "-d", nx_native, "-i", "#{patch_dir}/0001-nx-wasi-preopen-accessible-root.patch"
    end
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/lerna --version")

    output = shell_output("#{bin}/lerna init --independent 2>&1")
    assert_match "lerna success Initialized Lerna files", output
  end
end
