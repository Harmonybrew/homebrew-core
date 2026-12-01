class Shadcn < Formula
  desc "CLI for adding components to your project"
  homepage "https://ui.shadcn.com"
  url "https://registry.npmjs.org/shadcn/-/shadcn-4.23.1.tgz"
  sha256 "77b90293fed975ed3435d5a0ba9fa93663739703a446df465af6a22d9d1e18b7"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "af572c28197fb8f11b886f4206beb480f55e28110e96a2aee2bf9068cfbfe2ad"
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

    if OS.ohos?
      # OHOS: The CLI runs npm to scaffold projects; export npm_config_force so
      # those nested installs also skip the unsupported-platform metadata check.
      (bin/"shadcn").write_env_script libexec/"bin/shadcn", npm_config_force: "true"
    else
      bin.install_symlink libexec.glob("bin/*")
    end
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/shadcn --version")

    pipe_output = pipe_output("#{bin}/shadcn init -d 2>&1", "brew\n")
    assert_match "Project initialization completed.", pipe_output
    assert_path_exists "#{testpath}/brew/components.json"
  end
end
