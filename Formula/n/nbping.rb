class Nbping < Formula
  desc "Ping Tool in Rust with Real-Time Data and Visualizations"
  homepage "https://github.com/hanshuaikang/NBping"
  url "https://github.com/hanshuaikang/NBping/archive/refs/tags/v0.7.1.tar.gz"
  sha256 "1a73f125601cac5ddc456b15d58b5145b859c46da24ce2024288fe4343050e5d"
  license "MIT"
  head "https://github.com/hanshuaikang/NBping.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5d7f2c44de983051233489c2e174e4ebfa88ad64ce936e30243985cd1273ff67"
  end

  depends_on "rust" => :build

  if OS.ohos?
    # OHOS has no iputils ping (its toybox ping rejects `-V`) and Homebrew tests
    # run without a controlling terminal, so avoid pinger's backend probe and
    # fall back to a plain-text (non-TUI) mode when stdout is not a terminal.
    patch do
      file "Patches/nbping/ohos-toybox-headless.patch"
    end
  end

  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/nbping --version")

    # Fails in Linux CI with "No such device or address (os error 2)"
    return if OS.linux? && ENV["HOMEBREW_GITHUB_ACTIONS"]

    system bin/"nbping", "--count", "2", "brew.sh"
  end
end
