class Gitu < Formula
  desc "TUI Git client inspired by Magit"
  homepage "https://github.com/altsem/gitu"
  url "https://github.com/altsem/gitu/archive/refs/tags/v0.44.0.tar.gz"
  sha256 "4749822d6561690c37ba45c56b81582979798ae93acd704b850b834ca6b73c02"
  license "MIT"
  head "https://github.com/altsem/gitu.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7f8a0d0ff6842c45587946d3608886f78757a00a814efc76ed5f3fbd95061d12"
  end

  depends_on "rust" => :build

  on_linux do
    depends_on "zlib-ng-compat"
  end

  depends_on "util-linux" => :test if OS.ohos?

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
    generate_completions_from_executable(bin/"gitu", "completion")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/gitu --version")

    # `--print` renders one frame without setting up the terminal, which hangs without a TTY
    assert_match "No .git found in the current directory", shell_output("#{bin}/gitu --print 2>&1", 1)

    system "git", "init", "--initial-branch=main"
    (testpath/"README.md").write "hello"
    if OS.ohos?
      # CI has no TTY; script(1) provides a terminal with a usable size.
      assert_match "README.md",
                   shell_output("script -qec 'stty rows 24 cols 80; #{bin}/gitu --print' /dev/null")
    else
      assert_match "README.md", shell_output("#{bin}/gitu --print")
    end
  end
end
