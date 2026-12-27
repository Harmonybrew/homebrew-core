class Fisher < Formula
  desc "Plugin manager for the Fish shell"
  homepage "https://github.com/jorgebucaran/fisher"
  url "https://github.com/jorgebucaran/fisher/archive/refs/tags/5.0.0.tar.gz"
  sha256 "a58f93c34629bc0e456be5ca2fad6d059dbe3ff1d9035536325e827945f8a968"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "58168b8bdaabbd0e16a3f87b5e30f2a205c6f580813c86acc3601598d86b3f49"
  end

  depends_on "fish"

  def install
    fish_function.install "functions/fisher.fish"
    fish_completion.install "completions/fisher.fish"
  end

  test do
    system formula_opt_bin("fish")/"fish", "-c", "fisher install jethrokuan/z"
    assert_equal File.read(testpath/".config/fish/fish_plugins"), "jethrokuan/z\n"
  end
end
