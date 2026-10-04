class Zellij < Formula
  desc "Pluggable terminal workspace, with terminal multiplexer as the base feature"
  homepage "https://zellij.dev"
  url "https://github.com/zellij-org/zellij/archive/refs/tags/v0.45.1.tar.gz"
  sha256 "5cbe711437d2a61afd9287165f6aca0bcccb9ab1473633665a5b11ed55467852"
  license "MIT"
  revision 2
  head "https://github.com/zellij-org/zellij.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "27a5a2c62e46419f8baf6e7c834a25b984b24aa10048eac385b875b596bcbb17"
  end

  depends_on "rust" => :build

  on_linux do
    depends_on "openssl@3"
    depends_on "zlib-ng-compat"
  end

  # HarmonyOS builds need a CMake-driven toolchain (aws-lc-sys builds through
  # CMake on OHOS) plus the OHOS SDK and pkgconf to locate the SDK libraries.
  depends_on "cmake" => :build if OS.ohos?
  depends_on "make" => :build if OS.ohos?
  depends_on "ohos-sdk" => :build if OS.ohos?
  depends_on "pkgconf" => :build if OS.ohos?

  if OS.ohos?
    # close_fds 0.3.2 optimistically calls SYS_CLOSE_RANGE (436) on Linux and
    # expects ENOSYS to fall back; the HarmonyOS sandbox seccomp answers SIGSYS
    # instead, killing the process (intermittent startup crash in a fresh PTY).
    # Flipping MAY_HAVE_CLOSE_RANGE to false keeps every code path inside the
    # crate's /proc/self/fd + libc::close fallback, so no shim is needed.
    resource "close_fds" do
      url "https://static.crates.io/crates/close_fds/close_fds-0.3.2.crate"
      sha256 "3bc416f33de9d59e79e57560f450d21ff8393adcf1cdfc3e6d8fb93d5f88a2ed"

      patch do
        file "Patches/zellij/close_fds_no_close_range.patch"
      end
    end
  end

  deny_network_access!

  def fetch
    if OS.ohos?
      # Cargo.lock's curl 0.4.44 → socket2 0.4.9 lacks OHOS support; bump curl to 0.4.50
      # (loose isahc requirement allows it) pulls socket2 0.6.5. `--locked` stays consistent.
      system "cargo", "update", "--package", "curl", "--precise", "0.4.50"

      # Vendor the patched close_fds crate and re-resolve it here, where network
      # access is still allowed, so the offline build picks it up.
      resource("close_fds").stage { (buildpath/"vendor/close_fds").install Dir["*"] }
      open("Cargo.toml", "a") { |f| f.puts "[patch.crates-io]\nclose_fds = { path = \"vendor/close_fds\" }" }
      # Re-resolve just this package so --locked accepts the patched source.
      system "cargo", "update", "--package", "close_fds", "--precise", "0.3.2"
    end

    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Ensure that the `openssl` crate picks up the intended library.
    ENV["OPENSSL_DIR"] = formula_opt_prefix("openssl@3") if OS.linux?

    if OS.ohos?
      # OHOS_NDK_HOME must point to ohos-sdk keg root (not native/): aws-lc-sys's
      # build.rs double-appends "native/" to find ohos.toolchain.cmake. aws-lc-sys
      # only has OHOS support via CMake path; NO_ASM panics under --release.
      ENV["OHOS_NDK_HOME"] = formula_opt_prefix("ohos-sdk")
    end

    # Default features kept: pre-built .wasm plugins ship via include_bytes!;
    # vendored_curl/web_server_capability bundle their own C sources.
    system "cargo", "install", *std_cargo_args

    generate_completions_from_executable(bin/"zellij", "setup", "--generate-completion")
  end

  service do
    run [opt_bin/"zellij", "web"]
    keep_alive true
    environment_variables PATH: std_service_path_env
    log_path var/"log/zellij.log"
    error_log_path var/"log/zellij.log"
  end

  test do
    assert_match("keybinds", shell_output("#{bin}/zellij setup --dump-config"))
    assert_match("zellij #{version}", shell_output("#{bin}/zellij --version"))
  end
end
