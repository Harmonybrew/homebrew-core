class RpgCli < Formula
  desc "Your filesystem as a dungeon!"
  homepage "https://olano.dev/blog/deconstructing-the-role-playing-videogame/"
  url "https://github.com/facundoolano/rpg-cli/archive/refs/tags/1.2.0.tar.gz"
  sha256 "f3993abe7b73666bc3707760dcc650aa9190cd3e7f06be846a0b6adcbbc46663"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b206eaa9965e9dfefd67b7c107014052409ff72956235dc537a21035e06dd07d"
  end

  depends_on "rust" => :build

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    output = shell_output(bin/"rpg-cli").strip
    assert_match "hp", output
    assert_match "equip", output
    assert_match "item", output
  end
end
