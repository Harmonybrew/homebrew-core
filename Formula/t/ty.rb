class Ty < Formula
  desc "Extremely fast Python type checker, written in Rust"
  homepage "https://docs.astral.sh/ty/"
  url "https://files.pythonhosted.org/packages/cc/05/9fbfdda77442ea08d5afafe71574d77405f75e559500748c786c65130896/ty-0.0.114.tar.gz"
  sha256 "0d97342cbd1a569bcdc488d5c84712080000759a6d50c0a2dfe16ad6093aa82c"
  license "MIT"
  head "https://github.com/astral-sh/ty.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1296227b5391c5f78ad5cb9e864ea1b3d0a7a33f2fb00c74586eb47e071a5d12"
  end

  depends_on "rust" => :build

  if OS.ohos?
    # OHOS's musl-based toolchain cannot build the bundled jemalloc, so use
    # the system allocator instead (same approach as the ruff formula).
    patch do
      file "Patches/ty/0001-ohos-disable-jemalloc.patch"
    end
  end

  deny_network_access!

  def fetch
    # The sdist prunes some `ruff` workspace members but ships the full repo
    # Cargo.lock, so `cargo fetch --locked` would refuse to shrink it.
    system "cargo", "fetch", "--target", "host-tuple", "--manifest-path", "ruff/Cargo.toml"
  end

  def install
    ENV["TY_COMMIT_SHORT_HASH"] = tap.user
    ENV["TY_COMMIT_DATE"] = time.strftime("%F")
    system "cargo", "install", *std_cargo_args(path: "ruff/crates/ty")
    generate_completions_from_executable(bin/"ty", "generate-shell-completion")
  end

  test do
    assert_match version.major_minor_patch.to_s, shell_output("#{bin}/ty --version")

    (testpath/"bad.py").write <<~PYTHON
      def f(x: int) -> str:
          return x
    PYTHON

    shell_output("#{bin}/ty check #{testpath} 2>&1", 1)

    (testpath/"good.py").write <<~PYTHON
      def f(x: int) -> str:
          return str(x)
    PYTHON
    system bin/"ty", "check", testpath/"good.py"
  end
end
