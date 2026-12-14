class Mcat < Formula
  desc "Terminal image, video, directory, and Markdown viewer"
  homepage "https://github.com/Skardyy/mcat"
  url "https://github.com/Skardyy/mcat/archive/refs/tags/v0.7.0.tar.gz"
  sha256 "8a891bf49cbbfb5b1476d633841bbe2821936d8165591bd7d2d612b5122e90ae"
  license "MIT"
  head "https://github.com/Skardyy/mcat.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "96d6954893c859983a891a5923959ce950107d1d45e8545e8eecb41c5d118253"
  end

  depends_on "cmake" => :build if OS.ohos?
  depends_on "rust" => :build

  if OS.ohos?
    # shared_memory_fork is Linux-only and does not support OHOS.
    patch do
      file "Patches/mcat/0001-ohos-disable-shm-kitty-fast-path.patch"
    end
  end

  conflicts_with "mtools", because: "both install `mcat` binaries"

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Work around superenv breaking aws-lc-sys `-O0` needed to build CPU Jitter RNG
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?

    system "cargo", "install", *std_cargo_args(path: "crates/core")

    generate_completions_from_executable(bin/"mcat", "--generate", shells: [:bash, :zsh, :fish, :pwsh])
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/mcat --version")

    (testpath/"test.md").write <<~MD
      # Hello World

      This is a **test** of _mcat_!
    MD

    output = shell_output("#{bin}/mcat #{testpath}/test.md")
    assert_match "# Hello World\n\nThis is a **test** of _mcat_!", output
  end
end
