class Uv < Formula
  desc "Extremely fast Python package installer and resolver, written in Rust"
  homepage "https://docs.astral.sh/uv/"
  url "https://github.com/astral-sh/uv/archive/refs/tags/0.13.12.tar.gz"
  sha256 "da8b6683ba5b78de390e6a1196858d283e908020f251b0c6ba293dcaa0b038aa"
  license any_of: ["Apache-2.0", "MIT"]
  compatibility_version 1
  head "https://github.com/astral-sh/uv.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e46e93df5e4cbb8723f12d22b28c37ef34fe8f765fc19822e99cc2fc478f9152"
  end

  # aws-lc-sys needs an explicit CMake toolchain on OHOS.
  depends_on "cmake" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  # `uv python install` auto-signs the interpreters it downloads on OHOS.
  depends_on "musl-compat" if OS.ohos?
  depends_on "patchelf" if OS.ohos?

  if OS.ohos?
    # cap-primitives 4.0.3 attempts `openat2`, which OHOS app sandboxes kill
    # with SIGSYS. The patch makes it return ENOSYS so callers fall back to
    # the portable openat path.
    resource "cap-primitives" do
      url "https://static.crates.io/crates/cap-primitives/cap-primitives-4.0.3.crate"
      sha256 "8b5f74729fd2f44701d1a8eb47e906cdb3ccd9ec0f02baad85a744b791940b18"
      patch do
        file "Patches/uv/0008-cap-primitives-ohos-openat2.patch"
      end
    end
  end

  uses_from_macos "python" => :test
  uses_from_macos "bzip2"
  uses_from_macos "xz"

  # downloads wheels in test
  allow_network_access! :test

  def fetch
    if OS.ohos?
      # The OHOS patches add the `crates/ohos-sign` workspace member, so uv's
      # shipped Cargo.lock is stale and `cargo fetch --locked` aborts with
      # "cannot update the lock file ... because --locked was passed". Let
      # cargo update the lock; the install below still runs offline.
      #
      # cap-primitives is a path patch so cargo uses the patched copy above.
      resource("cap-primitives").stage do
        (buildpath/"vendor/cap-primitives").install Dir["*"]
      end
      File.write(buildpath/"Cargo.toml", <<~EOS, mode: "a")
        [patch.crates-io]
        cap-primitives = { path = "vendor/cap-primitives" }
      EOS
      # A path-patched crate must not keep the registry source/checksum in the
      # lock file; keep the version so cap-std's requirement is satisfied.
      inreplace buildpath/"Cargo.lock" do |s|
        s.sub!(/(\[\[package\]\]\nname = "cap-primitives"\nversion = "4\.0\.3"\n)source = .*\nchecksum = .*\n/, '\1')
      end

      args = std_cargo_fetch_args
      args.delete("--locked")
      system "cargo", "fetch", *args
    else
      system "cargo", "fetch", *std_cargo_fetch_args
    end
  end

  if OS.ohos?
    # ═══════════════════════════════════════════════════════════════════
    # OpenHarmony patches
    #
    # Problem: On HarmonyOS PC, the kernel refuses to dlopen an ELF without a
    # .codesign section, so downloaded Python interpreters and installed wheel
    # native modules must be code-signed.
    #
    #   0001: Skip ld --exec in musllinux detection
    #   0002: Skip ld --exec in libc detection
    #   0003: Vendored selfsign.rs (byte-identical to ohos-selfsign, kept in
    #         its own patch so it can be upgraded independently)
    #   0004: Adapt vendored selfsign.rs to an importable library
    #         (drop main(), export API)
    #   0005: Auto-sign wheel native modules on install (uv-install-wheel)
    #   0006: Auto-sign downloaded interpreters + disable bundled pip
    #   0007: Map HarmonyOS to linux (musllinux)
    #   0009: Skip glibc detection when musl was detected (ctypes is broken
    #         in the downloaded musl interpreters on OHOS)
    #   0010: Treat ctypes-based CPU probing as unavailable when libffi is
    #         broken, instead of surfacing a MemoryError warning
    # ═══════════════════════════════════════════════════════════════════

    patch do
      file "Patches/uv/0001-musllinux-skip-ld-exec.patch"
    end

    patch do
      file "Patches/uv/0002-libc-detect-skip-ld-exec.patch"
    end

    patch do
      file "Patches/uv/0003-vendor-selfsign-rs.patch"
    end

    patch do
      file "Patches/uv/0004-export-selfsign-lib.patch"
    end

    patch do
      file "Patches/uv/0005-autosign-wheels.patch"
    end

    patch do
      file "Patches/uv/0006-autosign-interpreters-and-disable-pip.patch"
    end

    patch do
      file "Patches/uv/0007-map-harmonyos-to-linux.patch"
    end

    patch do
      file "Patches/uv/0009-get-interpreter-info-skip-glibc-on-musl.patch"
    end

    patch do
      file "Patches/uv/0010-get-interpreter-info-cpu-info-ctypes.patch"
    end
  end

  def install
    # Work around superenv breaking aws-lc-sys `-O0` needed to build CPU Jitter RNG
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?

    ENV["UV_COMMIT_HASH"] = ENV["UV_COMMIT_SHORT_HASH"] = tap.user
    ENV["UV_COMMIT_DATE"] = time.strftime("%F")
    # See: https://github.com/astral-sh/uv/issues/15401
    ENV["JEMALLOC_SYS_WITH_LG_PAGE"] = "16" if Hardware::CPU.arm? && OS.linux?

    if OS.ohos?
      # jemalloc is unbuildable on OHOS.
      system "cargo", "install", *std_cargo_args(path: "crates/uv"), "--no-default-features"
    else
      system "cargo", "install", *std_cargo_args(path: "crates/uv")
    end

    generate_completions_from_executable(bin/"uv", "generate-shell-completion")
    generate_completions_from_executable(bin/"uvx", "--generate-shell-completion")
  end

  if OS.ohos?
    def caveats
      <<~EOS
        uv resolves OHOS as linux-musl (musllinux), so both the Python
        interpreters it downloads and the binary wheels it installs are musl
        builds. Every ELF is auto-signed on install, so downloaded
        interpreters and native modules work normally.

        Interpreters still come from astral-sh/python-build-standalone (uv's
        default source); on OHOS downloads prefer the Chinese mirror
        https://registry.npmmirror.com/-/binary/python-build-standalone and
        fall back to the official mirror / GitHub automatically.

        Wheels come from PyPI, uv's default index. Change the index with
        `uv pip install --index-url ...` or `export UV_DEFAULT_INDEX=...`.

        The pip bundled inside uv-downloaded interpreters is disabled
        (`python -m pip` fails loudly): pip-installed wheels would bypass uv's
        auto-signing. Use `uv add` or `uv pip install` instead.
      EOS
    end
  end

  test do
    (testpath/"requirements.in").write <<~REQUIREMENTS
      requests
    REQUIREMENTS

    compiled = shell_output("#{bin}/uv pip compile -q requirements.in")
    assert_match "This file was autogenerated by uv", compiled
    assert_match "# via requests", compiled

    assert_match "ruff 0.5.1", shell_output("#{bin}/uvx -q ruff@0.5.1 --version")
  end
end
