class RRig < Formula
  desc "R Installation Manager"
  homepage "https://github.com/r-lib/rig"
  url "https://github.com/r-lib/rig/archive/refs/tags/v0.11.1.tar.gz"
  sha256 "e6186c4fd550f1c31323d5732c95da78e8a2f0cafcd3e505264b2ec7f5a09da2"
  license "MIT"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d746a350312f868f6dc09f74b3eead3426548d2fe5ab51547ce281501902ca0e"
  end

  depends_on "rust" => :build
  # cmake is needed to build the bundled aws-lc-sys on OHOS.
  depends_on "cmake" => :build if OS.ohos?

  if OS.ohos?
    # rig 0.11.1 uses keyring on Linux, which pulls in zbus -> nix 0.29.
    # libc treats target_env = "ohos" like musl for cmsg_len, but nix 0.29
    # only checks target_env = "musl", so its Linux cmsg_len path does not
    # compile on OHOS. Backport the OHOS handling from nix 0.30.
    resource "nix" do
      url "https://static.crates.io/crates/nix/nix-0.29.0.crate"
      sha256 "71e2746dc3a24dd78b3cfcb7be93368c6de9963d30f43a6a73998a9cf4b17b46"

      patch do
        file "Patches/r-rig/0001-nix-0.29.0-ohos.patch"
      end
    end
  end

  conflicts_with "rig", because: "both install `rig` binary"

  deny_network_access!

  def fetch
    if OS.ohos?
      # Mount the patched crate as a path source via [patch.crates-io], then
      # re-resolve nix here while network access is still allowed, so the
      # offline build picks it up.
      resource("nix").stage { (buildpath/"vendor/nix").install Dir["*"] }
      File.write(buildpath/"Cargo.toml", <<~EOS, mode: "a")
        [patch.crates-io]
        nix = { path = "vendor/nix" }
      EOS
      system "cargo", "update", "--package", "nix@0.29.0", "--precise", "0.29.0"
    end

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
