class CloudflareWrangler < Formula
  desc "CLI tool for Cloudflare Workers"
  homepage "https://developers.cloudflare.com/workers/"
  url "https://registry.npmjs.org/wrangler/-/wrangler-4.171.0.tgz"
  sha256 "46a4bb495bde814b0fdd6ee0c3d725311c00a147b38ba7948f8098cedb71311c"
  license any_of: ["Apache-2.0", "MIT"]

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "98c980344924aa93086ff8a19cbdb04dff1f5d00b6976164f161f22ddc5a0483"
  end

  depends_on "node"

  if OS.ohos?
    # workerd is only published as prebuilt binaries for glibc Linux, macOS and
    # Windows, and cannot run on OHOS. Stub it so the JavaScript CLI and its
    # non-runtime commands work; the local Workers runtime stays unavailable.
    patch do
      file "Patches/cloudflare-wrangler/0001-support-ohos-without-workerd.patch"
    end
  end

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink Dir["#{libexec}/bin/wrangler*"]

    node_modules = libexec/"lib/node_modules/wrangler/node_modules"
    deuniversalize_machos node_modules/"fsevents/fsevents.node" if OS.mac?

    generate_completions_from_executable(bin/"wrangler", "complete", shells: [:bash, :zsh, :fish, :pwsh])
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/wrangler -v")
    assert_match "Required Worker name missing", shell_output("#{bin}/wrangler secret list 2>&1", 1)
  end
end
