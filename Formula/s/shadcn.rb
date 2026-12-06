class Shadcn < Formula
  desc "CLI for adding components to your project"
  homepage "https://ui.shadcn.com"
  url "https://registry.npmjs.org/shadcn/-/shadcn-4.24.0.tgz"
  sha256 "aeeb47d4ed8e71b1ea155852a97d8073ab3465b8d3cd6b331331e87e9fb13f73"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "53e1cf05cadef2dd95eb2cc5a50ebb5366fdff0eb484d74e3c2ac7ac26c00398"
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
