class Cspell < Formula
  desc "Spell checker for code"
  homepage "https://cspell.org"
  url "https://registry.npmjs.org/cspell/-/cspell-10.3.5.tgz"
  sha256 "28cbc1c57ca714c8014721b7dc09e1e983f1bcf024335109c99811ba90d15926"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "518eef34d6160e87e611ed9f2cd119bad2aaaeda127b2057c1d6b0495b6ea331"
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    # Skip linking cspell-esm binary, which is identical to cspell.
    bin.install_symlink libexec/"bin/cspell"

    # Replace code comment to build :all bottle
    node_modules = libexec/"lib/node_modules/cspell/node_modules"
    inreplace node_modules/"global-directory/index.js", "/opt/homebrew", ""
  end

  test do
    (testpath/"test.rb").write("misspell_worrd = 1")
    output = shell_output("#{bin}/cspell test.rb", 1)
    assert_match "test.rb:1:10 - Unknown word (worrd)", output
  end
end
