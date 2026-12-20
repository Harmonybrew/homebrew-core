class Skills < Formula
  desc "Open agent skills ecosystem"
  homepage "https://skills.sh"
  url "https://registry.npmjs.org/skills/-/skills-1.11.0.tgz"
  sha256 "57bf321648ffa65500fcb6e14bcdc5a3ca19316b7e4d2a000aa2ee8ab77d2509"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "06d69de178597b8810b4e7c7f4541e79b45c66ba48847436918b444ba78e0566"
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/skills --version")
    assert_match "No project skills found", shell_output("#{bin}/skills list")
    system bin/"skills", "init", "test-skill"
    assert_path_exists testpath/"test-skill/SKILL.md"
  end
end
