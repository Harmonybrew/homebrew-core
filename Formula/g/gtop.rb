class Gtop < Formula
  desc "System monitoring dashboard for terminal"
  homepage "https://github.com/aksakalli/gtop"
  url "https://registry.npmjs.org/gtop/-/gtop-1.1.5.tgz"
  sha256 "a8e90b828e33160c6a0ac4fb11231f292496e8049c0dac814e46fdd0c90817c1"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7035e0bd14b08364842c3a119fe46e0aada9ab56a559691f830161ce9b419639"
  end

  depends_on "node"

  def install
    if OS.ohos?
      # OHOS: Node reports process.platform as "openharmony", which is missing
      # from some dependencies' `os` allowlists (e.g. systeminformation), making
      # npm fail with EBADPLATFORM. --force bypasses this metadata-only check.
      system "npm", "install", *std_npm_args, "--force"
    else
      system "npm", "install", *std_npm_args
    end
    bin.install_symlink Dir[libexec/"bin/*"]
  end

  test do
    assert_match "Error: Width must be multiple of 2", shell_output("#{bin}/gtop 2>&1", 1)
  end
end
