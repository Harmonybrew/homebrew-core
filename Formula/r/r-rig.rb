class RRig < Formula
  desc "R Installation Manager"
  homepage "https://github.com/r-lib/rig"
  url "https://github.com/r-lib/rig/archive/refs/tags/v0.12.0.tar.gz"
  sha256 "4b9b035e118b7dacda29553278a75e42184e0646570f9798505d66cfbf07f7c2"
  license "MIT"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "037c8ebd5ebfaf11f00cfc41cbfbf98e3940a3e4375ca020eced72b2949ba513"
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

  # `build.rs` script for `rig` crate has a complicated logic for downloading resources at build-time
  # See https://github.com/r-lib/rig/blob/main/src/repos/allpackages_embed/generate.rs for more details
  # Allowing network access during `:build` phase to reduce maintenance burden for `:fetch` phase
  allow_network_access! :build

  def install
    if OS.ohos?
      # Mount the patched crate as a path source via [patch.crates-io] and
      # re-resolve nix before building. This cannot live in `fetch`, as a
      # custom `fetch` makes Homebrew force the build phase offline.
      resource("nix").stage { (buildpath/"vendor/nix").install Dir["*"] }
      File.write(buildpath/"Cargo.toml", <<~EOS, mode: "a")
        [patch.crates-io]
        nix = { path = "vendor/nix" }
      EOS
      system "cargo", "update", "--package", "nix@0.29.0", "--precise", "0.29.0"
    end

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
