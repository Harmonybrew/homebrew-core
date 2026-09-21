class Haraka < Formula
  desc "Fast, highly extensible, and event driven SMTP server"
  homepage "https://haraka.github.io/"
  url "https://registry.npmjs.org/Haraka/-/Haraka-3.3.4.tgz"
  sha256 "9be028d17681556491e98d3fd38aee10d255d394f2218f46335eb77484df7882"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2edcc18239be655b89c32dcfbcc0ba273e0338b4974b37b54b08ae2b67ec9a7c"
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")

    # Haraka ships init-script directories whose names end in `.d`
    # (`contrib/bsd-rc.d`, `contrib/debian-init.d`). Older Homebrew builds ran
    # `Keg#delete_node_gyp_debris!` over every `*.d` path under `node_modules`
    # and called `Pathname#delete` on them, which raised
    # "Directory not empty @ dir_s_rmdir" and aborted `brew bottle`.
    # These BSD/Debian init files are not used by the Homebrew package, so drop
    # them to keep bottling working.
    rm_r libexec.glob("lib/node_modules/Haraka/contrib/*.d")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/haraka --version")

    system bin/"haraka", "--install", testpath/"config"
    assert_path_exists testpath/"config/README"

    output = shell_output("#{bin}/haraka --list")
    assert_match "plugins/auth", output
  end
end
