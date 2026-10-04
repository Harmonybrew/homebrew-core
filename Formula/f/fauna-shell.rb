class FaunaShell < Formula
  desc "Interactive shell for FaunaDB"
  homepage "https://fauna.com/"
  url "https://registry.npmjs.org/fauna-shell/-/fauna-shell-4.0.0.tgz"
  sha256 "6dd5c853c1a62e72d6101741a498b3b9fe4db21e68ec2e024541b488b858c77f"
  license "MPL-2.0"
  revision 2

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "aa4341f10fcf4b132ed7a706b39f69b12515db1f2e03a0162d320e99ba09347a"
  end

  # Fauna Service Winding Down, https://news.ycombinator.com/item?id=43414742
  deprecate! date: "2025-06-22", because: :unmaintained
  disable! date: "2026-06-22", because: :unmaintained

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")

    # Remove incompatible pre-built binaries
    libexec.glob("lib/node_modules/fauna-shell/dist/{*.node,fauna}")
           .each { |f| rm(f) }

    if OS.ohos?
      # Fix os.userInfo() crash on HarmonyOS where getpwuid() returns NULL
      # (HarmonyOS does not register users in /etc/passwd)
      patch_dir = File.expand_path("../../Patches/fauna-shell", __dir__)
      pkg_dir = libexec/"lib/node_modules/fauna-shell"
      Dir[File.join(patch_dir, "*.patch")].sort.each do |patch_file|
        system "patch", "-p1", "-d", pkg_dir, "-i", patch_file
      end
    end
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/fauna --version")

    output = shell_output("#{bin}/fauna local --name local-fauna 2>&1", 1)
    assert_match "[StartContainer] Docker service is not available", output
  end
end
