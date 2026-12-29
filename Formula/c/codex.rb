class Codex < Formula
  desc "OpenAI's coding agent that runs in your terminal"
  homepage "https://github.com/openai/codex"
  url "https://github.com/openai/codex/archive/refs/tags/rust-v0.180.0.tar.gz"
  sha256 "fe7c2c5b7f594c902a23098c88529020372ad0f48227b2a01c16a15c7a6d115d"
  license "Apache-2.0"

  livecheck do
    url :stable
    regex(/^rust[._-]v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7782a93d017c02e51e30da818d76fa7ae2e708b88703e700db8f8f128878e8f6"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on "openssl@3"
  depends_on "ripgrep"
  # zstd-sys' bundled C sources assume glibc qsort_r; use the OHOS-aware zstd.
  depends_on "zstd" if OS.ohos?

  # Keep the v8 resources here consistent with the v8 version in Cargo.toml:
  #   https://github.com/openai/codex/blob/main/codex-rs/Cargo.toml
  # codex-code-mode-runtime enables the v8 sandbox feature, so use Codex's
  # matching pointer-compression + sandbox build instead of upstream's plain
  # rusty_v8 archive; its generated bindings must match the same release.
  resource "v8-archive" do
    url "https://github.com/openai/codex/releases/download/rusty-v8-v152.2.0/librusty_v8_ptrcomp_sandbox_release_aarch64-unknown-linux-musl.a.gz"
    sha256 "1a60f36a3dd8778802e6980668c4d65a3c7305d85a5d2debf466d9aa0daadd75"
  end

  resource "v8-binding" do
    url "https://github.com/openai/codex/releases/download/rusty-v8-v152.2.0/src_binding_ptrcomp_sandbox_release_aarch64-unknown-linux-musl.rs"
    sha256 "3e4d5fecdbe0f98a6017e69d7ca82519a77fb032c5eb5e4cdbecdd3e2ec519d5"
  end

  # The patches below only make sense on OpenHarmony; they are applied
  # from the tap's Patches/ directory and are guarded so non-OHOS platforms
  # keep upstream's unpatched source.
  if OS.ohos?
    # ═══════════════════════════════════════════════════════════════════
    # OpenHarmony patches
    #
    #   0001: Default daemon_auto_start back to false. The default home
    #         directory /storage/Users/currentUser is backed by hmdfs, which
    #         does not support unix domain socket files, so the shared
    #         app-server daemon cannot create its control socket under
    #         CODEX_HOME (upstream flipped it to true in 0.157.0).
    #   0002: Select no platform sandbox. The HongMeng kernel syscall-filters
    #         unshare() and landlock_* with SIGSYS kills, so neither the
    #         bubblewrap nor the Landlock sandbox backend can run;
    #         SandboxManager then falls back to SandboxType::None, upstream's
    #         own unsandboxed path for platforms without a backend.
    #   0003: codex-utils-pty (new in 0.158.0) binds
    #         posix_spawn_file_actions_addchdir_np directly on musl and looks
    #         it up with dlsym on glibc; the ohos env matches neither cfg, so
    #         `addchdir` is undefined (E0425). OHOS headers and link stub do not
    #         expose the symbol, so use the dlsym lookup here too: dlsym returns
    #         null and the crate falls back to its compatible spawn helper.
    #   0004: Disable upstream's thin LTO. Codex is a CLI tool, not a
    #         high-performance application; thin LTO adds 60+ minutes to
    #         link time.
    #   0005: Skip close_range(2) in the fork-time descriptor cleanup. The
    #         HongMeng kernel syscall-filters close_range with a SIGSYS kill,
    #         but the cleanup treats any failure as an error and only then
    #         falls back to a /proc/self/fd sweep, so the fallback never runs
    #         and every spawned command dies with exit 159 before executing.
    #         Go straight to the /proc/self/fd sweep on OHOS.
    #   0008: The terminal on HarmonyOS PC may consume Shift+Left/Right. Prefer the
    #         existing Alt+Up/Down bindings in question and queue hints.
    # ═══════════════════════════════════════════════════════════════════

    patch do
      file "Patches/codex/0001-disable-daemon-auto-start.patch"
    end

    patch do
      file "Patches/codex/0002-disable-sandbox-on-ohos.patch"
    end

    patch do
      file "Patches/codex/0003-pty-addchdir-dlsym-on-ohos.patch"
    end

    patch do
      file "Patches/codex/0004-disable-thin-lto.patch"
    end

    patch do
      file "Patches/codex/0005-skip-close-range-on-ohos.patch"
    end

    patch do
      file "Patches/codex/0008-prefer-alt-arrows-on-ohos.patch"
    end

    # These two crates are patched through resources instead of the shared
    # cargo cache: they are staged under buildpath/vendor and mounted as path
    # sources with [patch.crates-io] in fetch, so the build stays offline.
    # nix 0.29.0 predates target_env="ohos" in its cmsg_len selection and
    # still defines the apple-only GetCString helper unconditionally, which
    # recent rustc rejects through nix's #![deny(unused)].
    resource "nix" do
      url "https://static.crates.io/crates/nix/nix-0.29.0.crate"
      sha256 "71e2746dc3a24dd78b3cfcb7be93368c6de9963d30f43a6a73998a9cf4b17b46"

      patch do
        file "Patches/codex/0006-nix-ohos-compat.patch"
      end
    end

    resource "rustyline" do
      url "https://static.crates.io/crates/rustyline/rustyline-14.0.0.crate"
      sha256 "7803e8936da37efd9b6d4478277f4b2b9bb5cdb37a113e8d63222e58da647e63"

      patch do
        file "Patches/codex/0007-rustyline-ioctl-on-ohos.patch"
      end
    end
  end

  def fetch
    if OS.ohos?
      # Mount the patched crates as path sources via [patch.crates-io], then
      # re-resolve them here while network access is still allowed. The
      # workspace already declares a [patch.crates-io] table, so extend it
      # with per-crate tables rather than reopening the same table.
      resource("nix").stage { (buildpath/"vendor/nix").install Dir["*"] }
      resource("rustyline").stage { (buildpath/"vendor/rustyline").install Dir["*"] }
      File.write(buildpath/"codex-rs/Cargo.toml", <<~EOS, mode: "a")
        [patch.crates-io.nix]
        path = "../vendor/nix"

        [patch.crates-io.rustyline]
        path = "../vendor/rustyline"
      EOS
      system "cargo", "update", "--manifest-path", "codex-rs/Cargo.toml",
             "--package", "nix@0.29.0", "--precise", "0.29.0"
      system "cargo", "update", "--manifest-path", "codex-rs/Cargo.toml",
             "--package", "rustyline@14.0.0", "--precise", "14.0.0"
    end

    system "cargo", "fetch", *std_cargo_fetch_args, "--manifest-path", "codex-rs/Cargo.toml"
  end

  def install
    cd "codex-rs" do
      ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1"
      ENV["OPENSSL_NO_VENDOR"] = "1"
      ENV["OPENSSL_DIR"] = formula_opt_prefix("openssl@3")
      ENV["ZSTD_SYS_USE_PKG_CONFIG"] = "1" if OS.ohos?

      # Upstream keeps line-tables-only debug info in the release profile and
      # relies on its packaging step to strip it. cargo install would otherwise
      # install ~1.5GB of debug sections, so drop them and strip at link time.
      ENV["CARGO_PROFILE_RELEASE_DEBUG"] = "false"
      ENV["CARGO_PROFILE_RELEASE_STRIP"] = "symbols"

      # Deep async nesting + tracing::instrument (exec, cli, app-server, ...)
      # exceeds rustc's default recursion limit (128) on brew's newer rustc
      # (1.98.0 vs upstream's pinned 1.95.0), failing with
      # "error: queries overflow the depth limit!" (query depth 130+).
      # Upstream only sets #![recursion_limit = "256"] in app-server/mcp-server,
      # so raise it on every workspace crate root in one pass; otherwise each
      # newly-compiled crate (exec, cli, code-mode-host, ...) fails in turn.
      Dir.glob(["*/src/lib.rs", "*/src/main.rs", "ext/*/src/lib.rs", "ext/*/src/main.rs"]).each do |crate_root|
        next if File.read(crate_root).include?("recursion_limit")

        inreplace crate_root, /\A/, "#![recursion_limit = \"256\"]\n"
      end

      if OS.ohos?
        ENV["RUSTY_V8_ARCHIVE"] = resource("v8-archive").cached_download
        ENV["RUSTY_V8_SRC_BINDING_PATH"] = resource("v8-binding").cached_download

        # Link clang's builtins library (provides __clear_cache needed by V8)
        builtins = Utils.safe_popen_read("clang", "--print-libgcc-file-name").strip
        ENV.append "RUSTFLAGS", "-L #{File.dirname(builtins)} -C link-arg=-l:libclang_rt.builtins.a"
      end

      # Limit build parallelism to half of available CPU cores to prevent OOM errors
      jobs = [(ENV.make_jobs.to_i / 2), 1].max

      cargo_args = %W[
        --jobs
        #{jobs}
        --locked
        --offline
        --root=#{prefix}
      ]

      system "cargo", "install", *cargo_args, "--path=cli", "--bin", "codex"
      system "cargo", "install", *cargo_args, "--path=code-mode-host", "--bin", "codex-code-mode-host"
    end
  end

  def caveats
    <<~EOS
      This build disables two upstream features that HarmonyOS cannot support:

      App-server daemon
        The default home directory /storage/Users/currentUser is backed by
        hmdfs, which does not support unix domain socket files, so CODEX_HOME
        cannot host the daemon's control socket.
        Unavailable: `codex agents`, `codex queue`, remote control.

      Command sandboxing
        The HongMeng kernel syscall-filters unshare() and landlock_* with
        SIGSYS kills. Commands run unsandboxed. Approval prompts are the
        only execution guard. Review permissions carefully.
    EOS
  end

  test do
    require "json"

    # Boot-time health check: exercises config loading, auth state probing
    # and environment detection rather than just argument parsing. Pin
    # CODEX_HOME so the auth check deterministically reports no credentials
    # (exit 1) instead of depending on the test host's login state.
    doctor = shell_output("CODEX_HOME=#{testpath} #{bin}/codex doctor", 1)
    assert_match "no Codex credentials were found", doctor

    # The model catalog must render; codex is useless if this regresses.
    models = JSON.parse(shell_output("#{bin}/codex debug models"))
    refute_empty models.fetch("models")

    # Patch 0001 disables the app-server daemon; verify the flag actually
    # evaluates to false at runtime. Only meaningful where that patch applies.
    assert_match(/^daemon_auto_start\s+stable\s+false$/, shell_output("#{bin}/codex features list")) if OS.ohos?

    # Boot the main TUI process in a pty: without credentials it must reach
    # the login prompt. Catches runtime breakage (bad linking, missing
    # resources, panics) that --help never touches. The TUI waits for
    # terminal query responses before rendering, so answer them.
    require "pty"
    require "io/console"
    require "timeout"

    output = +""
    PTY.spawn({ "TERM" => "xterm-256color", "CODEX_HOME" => testpath }, bin/"codex") do |r, w, pid|
      r.winsize = [24, 80]
      begin
        Timeout.timeout(15) do
          loop do
            chunk = r.readpartial(4096)
            output << chunk
            w.write "\e[?0u" if chunk.include?("\e[?u")
            w.write "\e]10;rgb:ffff/ffff/ffff\e\\" if chunk.include?("]10;?")
            w.write "\e]11;rgb:0000/0000/0000\e\\" if chunk.include?("]11;?")
            w.write "\e[?1;2c" if chunk.include?("\e[c")
          end
        end
      rescue Timeout::Error, Errno::EIO, EOFError
        # Expected once the TUI has printed its prompt and the pty is closed.
      ensure
        begin
          Process.kill "TERM", pid
          Process.wait pid
        rescue Errno::ESRCH, Errno::ECHILD
          # The process may have already exited before the signal/wait.
        end
      end
    end
    assert_match "Sign in with ChatGPT", output

    # No better offline check exists for the code-mode host (its stdio
    # protocol is private and versioned), so a plain boot check stays.
    system bin/"codex-code-mode-host", "--help"
  end
end
