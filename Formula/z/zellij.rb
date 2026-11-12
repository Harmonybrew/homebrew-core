class Zellij < Formula
  desc "Pluggable terminal workspace, with terminal multiplexer as the base feature"
  homepage "https://zellij.dev"
  url "https://github.com/zellij-org/zellij/archive/refs/tags/v0.46.0.tar.gz"
  sha256 "2dfa237fea447f3cc98954e81b0097b9d25841010036720e11f67880fe7861f0"
  license "MIT"
  head "https://github.com/zellij-org/zellij.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "27a5a2c62e46419f8baf6e7c834a25b984b24aa10048eac385b875b596bcbb17"
  end

  depends_on "rust" => :build

  uses_from_macos "curl"

  on_linux do
    depends_on "openssl@4" => :build
    depends_on "pkgconf" => :build
  end

  # OpenHarmony builds need a CMake-driven toolchain (aws-lc-sys builds through
  # CMake on OHOS) plus the OHOS SDK to locate the SDK libraries.
  depends_on "cmake" => :build if OS.ohos?
  depends_on "make" => :build if OS.ohos?
  depends_on "ohos-sdk" => :build if OS.ohos?

  if OS.ohos?
    # close_fds 0.3.2 optimistically calls SYS_CLOSE_RANGE (436) on Linux and
    # expects ENOSYS to fall back; the OpenHarmony sandbox seccomp answers SIGSYS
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

  # Updates for yanked chacha20 and minimum openssl-sys to use OpenSSL 4
  patch :DATA

  deny_network_access!

  def openssl = deps.map(&:name).find { |d| d.match?(/^openssl(@\d+(\.\d+)*)?$/) }

  def fetch
    if OS.ohos?
      # isahc still pulls curl 0.4.44 → socket2 0.4.9, which has no OHOS
      # support; bump curl to 0.4.50 so it pulls socket2 0.6.5. `--locked`
      # stays consistent.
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
    ENV["OPENSSL_DIR"] = formula_opt_prefix(openssl) if OS.linux?

    if OS.ohos?
      # OHOS_NDK_HOME must point to ohos-sdk keg root (not native/): aws-lc-sys's
      # build.rs double-appends "native/" to find ohos.toolchain.cmake. aws-lc-sys
      # only has OHOS support via CMake path; NO_ASM panics under --release.
      ENV["OHOS_NDK_HOME"] = formula_opt_prefix("ohos-sdk")

      # The native terminal client needs glutin/winit, whose x11 and wayland
      # platforms are both compiled out when target_env is "ohos". Keep the
      # core multiplexer and web server instead of that GPU-backed client.
      features = %w[plugins_from_target web_server_capability]
    else
      features = %w[plugins_from_target web_server_capability terminal]
    end

    # Remove vendored_curl from default features
    system "cargo", "install", "--no-default-features", *std_cargo_args(features:)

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

__END__
diff --git a/Cargo.lock b/Cargo.lock
index 592e22320..72c51a0f4 100644
--- a/Cargo.lock
+++ b/Cargo.lock
@@ -698,9 +698,9 @@ dependencies = [
 
 [[package]]
 name = "chacha20"
-version = "0.10.1"
+version = "0.10.2"
 source = "registry+https://github.com/rust-lang/crates.io-index"
-checksum = "d524456ba66e72eb8b115ff89e01e497f8e6d11d78b70b1aa13c0fbd97540a81"
+checksum = "65c35e4b699c7e15ccbe7ee35c005e4fc0a278d22238a2857e6ce2dadeda1b06"
 dependencies = [
  "cfg-if",
  "cpufeatures 0.3.0",
@@ -3354,9 +3354,9 @@ dependencies = [
 
 [[package]]
 name = "openssl-sys"
-version = "0.9.111"
+version = "0.9.114"
 source = "registry+https://github.com/rust-lang/crates.io-index"
-checksum = "82cab2d520aa75e3c58898289429321eb788c3106963d0dc886ec7a5f4adc321"
+checksum = "13ce1245cd07fcc4cfdb438f7507b0c7e4f3849a69fd84d52374c66d83741bb6"
 dependencies = [
  "cc",
  "libc",
