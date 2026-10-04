class Superseedr < Formula
  desc "BitTorrent Client in your Terminal"
  homepage "https://github.com/Jagalite/superseedr"
  url "https://github.com/Jagalite/superseedr/archive/refs/tags/v1.0.15.tar.gz"
  sha256 "ca658aefa9d39656cffc8af2a0005bf27f9d61bc8d97afdb059dbd970cc89bfa"
  license "GPL-3.0-or-later"
  head "https://github.com/Jagalite/superseedr.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a5ef6899f4e3d138b3c9f63b695f6817f561410c137078305ead4cd6218b743a"
  end

  # HarmonyOS: the OHOS build environment doesn't provide cmake, which the
  # aws-lc-sys build path requires (upstream images have it preinstalled).
  depends_on "cmake" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "rust" => :build

  deny_network_access!

  def fetch
    if OS.ohos?
      # Since 1.0.15 the default `webtorrent` feature pulls in webrtc-util,
      # which pins nix = "0.26". nix 0.26.4 has no OHOS support: libc treats
      # target_env = "ohos" like musl, but nix only checks target_env = "musl"
      # and therefore references symbols/constants that libc does not provide
      # on the OHOS target (aarch64-unknown-linux-ohos). Vendor the dependency
      # tree, patch nix to treat OHOS like musl, and mount the patched copy via
      # [patch.crates-io]. A path source also skips .cargo-checksum.json
      # verification of the patched crate. This runs in `fetch` because it
      # needs network access, while the build phase is offline.
      system "cargo", "vendor", "--locked", "--versioned-dirs", "vendor"
      (buildpath/".cargo").mkpath
      File.write(buildpath/".cargo/config.toml", <<~EOS)
        [source.crates-io]
        replace-with = "vendored-sources"

        [source.vendored-sources]
        directory = "vendor"
      EOS
      system "patch", "-p1", "-d", "vendor/nix-0.26.4",
             "-i", tap.path/"Patches/superseedr/0001-nix-0.26.4-ohos.patch"
      File.write(buildpath/"Cargo.toml", <<~EOS, mode: "a")
        [patch.crates-io]
        nix = { path = "vendor/nix-0.26.4" }
      EOS
      system "cargo", "update", "-p", "nix@0.26.4"
    end

    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # HarmonyOS: the compiler shim (superenv) overrides the -O0 that
    # jitterentropy (vendored in aws-lc-sys) requires; opt out instead of
    # compiling AWS-LC at -O0.
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?
    system "cargo", "install", *std_cargo_args
  end

  test do
    # superseedr is a TUI application
    assert_match version.to_s, shell_output("#{bin}/superseedr --version")
  end
end
