class Lnk < Formula
  desc "Git-native dotfiles management that doesn't suck"
  homepage "https://github.com/yarlson/lnk"
  url "https://github.com/yarlson/lnk/archive/refs/tags/v0.10.0.tar.gz"
  sha256 "cece6c445c68e82b40bb57acb3f7323e0ee6e992394ba0b20026e89c4dd1920a"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a34ec3fc8553be0f8aaf8f174366b35bf07691e55f2e9a997d0a199e8705f3ad"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args

    generate_completions_from_executable(bin/"lnk", "completion")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/lnk --version")
    assert_match "lnk repository not initialized", shell_output("#{bin}/lnk list 2>&1", 1)

    (testpath/".vimrc").write "set number\n"
    system bin/"lnk", "init"
    system bin/"lnk", "add", testpath/".vimrc"
    assert_predicate testpath/".vimrc", :symlink?
    assert_equal "set number\n", (testpath/".config/lnk/.vimrc").read
    assert_match ".vimrc", shell_output("#{bin}/lnk list")
  end
end
