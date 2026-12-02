class Zellij < Formula
  desc "Pluggable terminal workspace, with terminal multiplexer as the base feature"
  homepage "https://zellij.dev"
  url "https://github.com/zellij-org/zellij/archive/refs/tags/v0.46.1.tar.gz"
  sha256 "f512621f3f54970ba46fc736e0f6581a438db9da1e5c3a8b69b314296f938a80"
  license "MIT"
  revision 1
  head "https://github.com/zellij-org/zellij.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8814bce98903131d40d56c10db79d8b071df51039078401830ce976898f737ad"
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

  deny_network_access!

  def openssl = deps.map(&:name).find { |d| d.match?(/^openssl(@\d+(\.\d+)*)?$/) }

  def fetch
    if OS.ohos?
      # isahc still pulls curl 0.4.44 → socket2 0.4.9, which has no OHOS
      # support; bump curl to 0.4.50 so it pulls socket2 0.6.5. `--locked`
      # stays consistent.
      system "cargo", "update", "--package", "curl", "--precise", "0.4.50"

      # tokio 1.44.2 has a spurious pidfd-readiness panic in the child reaper
      # used by session_suggestions; fixed in tokio 1.48.0.
      system "cargo", "update", "--package", "tokio", "--precise", "1.48.0"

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

    if OS.ohos?
      # HiShell points TMPDIR at hmdfs, which rejects AF_UNIX bind().
      (bin/"zellij").rename(bin/"zellij.real")
      (bin/"zellij").write <<~SH
        #!/bin/sh
        export TMPDIR=/tmp
        exec "#{formula_opt_bin("zellij")}/zellij.real" "$@"
      SH
      chmod 0755, bin/"zellij"
    end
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

