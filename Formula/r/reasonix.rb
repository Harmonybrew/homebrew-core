class Reasonix < Formula
  desc "Cache-first DeepSeek coding agent for the terminal"
  homepage "https://github.com/esengine/DeepSeek-Reasonix"
  url "https://github.com/esengine/DeepSeek-Reasonix/archive/refs/tags/v2.53.1.tar.gz"
  sha256 "63373763b225ec489e1b25f96f38d6b127cf162391d7e007a41b0beaec2cad42"
  license "MIT"

  # CLI releases are tagged `v*` while desktop releases are tagged `desktop-v*`
  # and are often published first, so only match the `v*` tags.
  livecheck do
    url :stable
    strategy :github_releases
    regex(/\Av(\d+(?:\.\d+)+)\z/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "155b21cb17837b44d8aabbb6d492d25955765aff1ee1e769283c9078b635ac81"
  end

  depends_on "go" => :build

  # Harmonybrew-only tap patches (upstream homebrew-core carries no patches for
  # this formula); guard them to OHOS so non-OHOS evaluation stays untouched.
  if OS.ohos?
    # Disable the CLI's built-in `reasonix upgrade`/`update` command so a
    # Homebrew-managed install can only be upgraded through `brew upgrade reasonix`.
    patch do
      file "Patches/reasonix/0001-disable-self-upgrade.patch"
    end

    # OpenHarmony has no writable OS-wide /tmp, so resolve the config-lock
    # directory through os.TempDir() (per-user TMPDIR / app cache dir) instead
    # of the hardcoded /tmp path.
    patch do
      file "Patches/reasonix/0002-use-tmpdir-for-config-locks.patch"
    end
  end

  def install
    ENV["CGO_ENABLED"] = "0"
    ldflags = "-s -w -X main.version=v#{version}"
    system "go", "build", *std_go_args(ldflags:), "./cmd/reasonix"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/reasonix --version")
  end
end
