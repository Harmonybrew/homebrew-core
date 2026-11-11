class CcSwitchCli < Formula
  desc "All-in-one assistant tool for Claude Code, Codex, Gemini, OpenCode and OpenClaw"
  homepage "https://github.com/SaladDay/cc-switch-cli"
  url "https://github.com/SaladDay/cc-switch-cli/archive/refs/tags/v5.11.3.tar.gz"
  sha256 "e54d386336e91200161b701d31c6877a20cb0c5a3bcfd6da8b8036523c805c76"
  license "MIT"
  revision 1
  head "https://github.com/SaladDay/cc-switch-cli.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c6415344c1a1360b23daccb64329977d63e94b7dfe2aeef28a209476f996dee6"
  end

  depends_on "pkgconf" => :build if OS.ohos?
  depends_on "rust" => :build

  # zstd-sys' bundled C sources assume glibc qsort_r; use the OHOS-aware zstd.
  depends_on "zstd" if OS.ohos?

  if OS.ohos?
    # rquickjs-sys 0.8.1 does not ship pre-generated bindings for the OHOS
    # target; stage the crate as a resource and patch it locally instead of
    # modifying the shared cargo cache.
    resource "rquickjs-sys" do
      url "https://static.crates.io/crates/rquickjs-sys/rquickjs-sys-0.8.1.crate"
      sha256 "4bc352c6b663604c3c186c000cfcc6c271f4b50bc135a285dd6d4f2a42f9790a"
    end

    # Upstream rejects a managed config directory that is writable by group or
    # other users. OpenHarmony user storage (/storage/Users/currentUser)
    # creates directories group-writable, so cc-switch cannot run there; relax
    # the check to only reject directories writable by other users.
    patch do
      file "Patches/cc-switch-cli/0001-relax-config-dir-permissions.patch"
    end
  end

  deny_network_access!

  def fetch
    if OS.ohos?
      # Mount the crate as a path source via [patch.crates-io], then re-resolve
      # it here while network access is still allowed, so the build phase can
      # run offline against the updated lockfile.
      resource("rquickjs-sys").stage { (buildpath/"vendor/rquickjs-sys").install Dir["*"] }
      File.write(buildpath/"src-tauri/Cargo.toml", <<~EOS, mode: "a")
        [patch.crates-io]
        rquickjs-sys = { path = "../vendor/rquickjs-sys" }
      EOS
      system "cargo", "update", "--manifest-path", "src-tauri/Cargo.toml",
             "--package", "rquickjs-sys@0.8.1", "--precise", "0.8.1"

      # rquickjs-sys builds bindings/<target>.rs and OHOS has no pre-generated
      # file. OpenHarmony's libc is musl-based, so the musl bindings are
      # ABI-compatible; copy them into the vendored source.
      bindings = buildpath/"vendor/rquickjs-sys/src/bindings"
      cp bindings/"aarch64-unknown-linux-musl.rs", bindings/"aarch64-unknown-linux-ohos.rs"
    end

    system "cargo", "fetch", *std_cargo_fetch_args, "--manifest-path", "src-tauri/Cargo.toml"
  end

  def install
    ENV["ZSTD_SYS_USE_PKG_CONFIG"] = "1" if OS.ohos?

    system "cargo", "install", *std_cargo_args(path: "src-tauri")
    generate_completions_from_executable(bin/"cc-switch", "completions")
  end

  test do
    ENV["HOME"] = testpath.to_s
    ENV["XDG_CONFIG_HOME"] = (testpath/".config").to_s
    ENV["CODEX_HOME"] = (testpath/".codex").to_s
    ENV["CC_SWITCH_CONFIG_DIR"] = (testpath/"cc-switch").to_s
    ENV["ANTHROPIC_API_KEY"] = "cc-switch-test-api-key"
    ENV["CC_SWITCH_BREW_TEST"] = "1"

    output = shell_output("#{bin}/cc-switch env check -a claude")
    assert_match "ANTHROPIC_API_KEY", output
    assert_match "cc-switch-test-api-key", output
    assert_match "conflict", output
  end
end
