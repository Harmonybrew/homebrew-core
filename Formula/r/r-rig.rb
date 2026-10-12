class RRig < Formula
  desc "R Installation Manager"
  homepage "https://github.com/r-lib/rig"
  url "https://github.com/r-lib/rig/archive/refs/tags/v0.11.0.tar.gz"
  sha256 "7db832e504371b12fd0d43611ccb4530572da3b679133a8ce33577752d374604"
  license "MIT"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 2
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c34be9282571c735a6f0fac6fba1f909386d10f632eb2a476a1ba214dc7b53f7"
  end

  depends_on "rust" => :build
  # cmake is needed to build the bundled aws-lc-sys on OHOS.
  depends_on "cmake" => :build if OS.ohos?

  conflicts_with "rig", because: "both install `rig` binary"

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # aws-lc-sys jitter entropy is not available on OHOS.
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?

    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/rig --version")
    output = shell_output("#{bin}/rig default 2>&1", 1)
    assert_match "No default R version is set", output
  end
end
