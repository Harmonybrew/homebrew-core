class GLs < Formula
  desc "Powerful and cross-platform ls"
  homepage "https://equationzhao.github.io/g/"
  url "https://github.com/Equationzhao/g/archive/refs/tags/v0.31.2.tar.gz"
  sha256 "a1ef8a6872fa80625287c19167152081b833abc4db88910ab145b35b3bbc6da3"
  license "MIT"
  head "https://github.com/Equationzhao/g.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "92937ed9dd3bedd29f97c991d1d2e06b46f187d2d303ad2ea7e25fff8bf5ee44"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(output: bin/"g")

    bash_completion.install "completions/bash/g-completion.bash" => "g"
    fish_completion.install "completions/fish/g.fish"
    zsh_completion.install "completions/zsh/_g"
    man1.install buildpath.glob("man/*.1.gz")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/g -v")
    touch "test.txt"
    assert_match "test.txt", shell_output("#{bin}/g --no-config --hyperlink=never --color=never --no-icon .")
  end
end
