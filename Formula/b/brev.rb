class Brev < Formula
  desc "CLI tool for managing workspaces provided by brev.dev"
  homepage "https://developer.nvidia.com/brev"
  url "https://github.com/brevdev/brev-cli/archive/refs/tags/v0.6.337.tar.gz"
  sha256 "46013407e0592184eeb848890e8f42f2dd74b851c5fed03e602c40d722a740ef"
  license "MIT"
  head "https://github.com/brevdev/brev-cli.git", branch: "main"

  # Upstream appears to use GitHub releases to indicate that a version is
  # released (and some tagged versions don't end up as a release), so it's
  # necessary to check release versions instead of tags.
  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c411be5759907d34ece3886dbe17779bbf7d921a3e98afc462203749fd796721"
  end

  depends_on "go" => :build

  allow_network_access! :test

  if OS.ohos?
    # OpenHarmony has no NVIDIA NVML driver, and go-nvml relies on unresolved
    # symbols that the musl dynamic loader cannot resolve. Build without the
    # NVML GPU probe and use a no-op implementation on OHOS instead.
    patch do
      file "Patches/brev/0001-ohos-disable-nvml.patch"
    end
  end

  def fetch
    system "go", "mod", "download"
  end

  def install
    ENV["CGO_ENABLED"] = "1" if OS.linux? && Hardware::CPU.arm?

    ldflags = "-X github.com/brevdev/brev-cli/pkg/cmd/version.Version=v#{version}"
    if OS.ohos?
      # Build with the OHOS tag that selects the no-op GPU probe above.
      system "go", "build", *std_go_args(ldflags:), "-tags=ohos"
    else
      system "go", "build", *std_go_args(ldflags:)
    end

    generate_completions_from_executable(bin/"brev", shell_parameter_format: :cobra)
  end

  test do
    system bin/"brev", "healthcheck"
  end
end
