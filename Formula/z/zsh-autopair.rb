class ZshAutopair < Formula
  desc "Auto-close and delete matching delimiters in zsh"
  homepage "https://github.com/hlissner/zsh-autopair"
  url "https://github.com/hlissner/zsh-autopair/archive/refs/tags/v1.0.tar.gz"
  sha256 "4b6f4d20d89ea08fd239089ad4133cff5ebdb71f07f589d5e41d0814d4cf4165"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "35554d3e4c4fc768402d6c2ac051174a5f5a2c04fda3885453d6efbed2318b79"
  end

  uses_from_macos "zsh" => :test

  deny_network_access!

  def install
    pkgshare.install "autopair.zsh"
  end

  def caveats
    <<~EOS
      To activate autopair, add the following at the end of your .zshrc:

        source #{HOMEBREW_PREFIX}/share/zsh-autopair/autopair.zsh

      You will also need to restart your terminal for this change to take effect.
    EOS
  end

  test do
    zsh_command = "source #{pkgshare}/autopair.zsh && echo $AUTOPAIR_PAIRS"
    assert_match "\" } ' ) ] `", shell_output("zsh -c '#{zsh_command}'")
  end
end
