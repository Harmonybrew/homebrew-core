class CloudflareWrangler < Formula
  desc "CLI tool for Cloudflare Workers"
  homepage "https://developers.cloudflare.com/workers/"
  url "https://registry.npmjs.org/wrangler/-/wrangler-4.173.1.tgz"
  sha256 "08cf83eeaaec70b06f878bfbd5e810c2dbff71bd126c7e012ba084f440749327"
  license any_of: ["Apache-2.0", "MIT"]

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8aec70f2c0fde4d48d41a99be72cd72e8e8f574513c6dce593708b7d446394fd"
  end

  depends_on "node"

  allow_network_access! :build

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
