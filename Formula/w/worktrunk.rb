class Worktrunk < Formula
  desc "CLI for Git worktree management, designed for parallel AI agent workflows"
  homepage "https://worktrunk.dev"
  url "https://github.com/max-sixty/worktrunk/archive/refs/tags/v0.85.1.tar.gz"
  sha256 "d3a855a669218e4d838df7ebf9435067248b26a980a7d713e5a1112a4d20a813"
  license any_of: ["Apache-2.0", "MIT"]
  head "https://github.com/max-sixty/worktrunk.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3b9714b60382c99a04ad1fb03b109fdb9f3f64367cce429c3a4e1a5f5f0e646f"
  end

  depends_on "rust" => :build
  # Harmonybrew: keep the OHOS dependency set unchanged (the existing arm64_ohos
  # bottle predates this), so the git test dependency is only declared off-OHOS;
  # upstream needs git 2.43+ for the `test do` block.
  depends_on "git" => :test unless OS.ohos?

  conflicts_with "wiredtiger", because: "both install `wt` binaries"

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    ENV["VERGEN_GIT_DESCRIBE"] = "v#{version}"

    system "cargo", "install", *std_cargo_args
    generate_completions_from_executable(bin/"wt", "config", "shell", "completions")
  end

  test do
    system "git", "init", "test-repo"

    cd "test-repo" do
      system "git", "config", "user.email", "test@example.com"
      system "git", "config", "user.name", "Test User"
      system "git", "commit", "--allow-empty", "-m", "Initial commit"

      # Test that wt can list worktrees (output includes worktree count)
      output = shell_output("#{bin}/wt list 2>&1")
      assert_match "Showing 1 worktree", output
    end
  end
end
