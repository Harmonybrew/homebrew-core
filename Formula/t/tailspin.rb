class Tailspin < Formula
  desc "Log file highlighter"
  homepage "https://github.com/bensadeh/tailspin"
  url "https://github.com/bensadeh/tailspin/archive/refs/tags/7.0.0.tar.gz"
  sha256 "45fafd0b3b43de6490a1a4a86a071f0db3d2a8e3f260b50def131c6996a2930e"
  license "MIT"
  head "https://github.com/bensadeh/tailspin.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a159bf5de8a1a58f6dc1754b2e8e33ab7abdab49a35323ce74cd4947487591a4"
  end

  depends_on "rust" => :build

  # OHOS does not provide the `less` pager that tailspin uses by default.
  depends_on "less" if OS.ohos?

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args

    bash_completion.install "completions/tspin.bash" => "tspin"
    fish_completion.install "completions/tspin.fish"
    zsh_completion.install "completions/tspin.zsh" => "_tspin"
    man1.install "man/tspin.1"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/tspin --version")

    (testpath/"test.log").write("test\n")
    system bin/"tspin", "test.log"
  end
end
