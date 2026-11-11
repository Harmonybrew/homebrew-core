class TreCommand < Formula
  desc "Tree command, improved"
  homepage "https://github.com/dduan/tre"
  url "https://github.com/dduan/tre/archive/refs/tags/v0.4.0.tar.gz"
  sha256 "280243cfa837661f0c3fff41e4a63c6768631073c9f6ce9982d9ed08e038788a"
  license "MIT"
  revision 1
  head "https://github.com/dduan/tre.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "265b109389bd4dd7d52f74e2d100ed93d219908d0d438f65ab61a3d6ead1f6f3"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    if OS.ohos?
      system "cargo", "update", "--package", "libc", "--precise", "0.2.152"
    end
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    ENV["SHELL_COMPLETIONS_DIR"] = buildpath/"completions"

    system "cargo", "install", *std_cargo_args
    man1.install "manual/tre.1"

    bash_completion.install "completions/tre.bash" => "tre"
    fish_completion.install "completions/tre.fish"
    zsh_completion.install "completions/_tre"
  end

  test do
    (testpath/"foo.txt").write("")
    assert_match("── foo.txt", shell_output("#{bin}/tre"))
  end
end
