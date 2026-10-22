class Rustup < Formula
  desc "Rust toolchain installer"
  homepage "https://rust-lang.github.io/rustup/"
  license any_of: ["Apache-2.0", "MIT"]
  compatibility_version 1
  head "https://github.com/rust-lang/rustup.git", branch: "main"

  stable do
    # TODO: Remove curl when release has following:
    # https://github.com/rust-lang/rustup/commit/747057342d4616d6cd2cda6b00826c0ebdd0e671

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "21ce304fb84fd16f8d9d2872037943e73d26d7197a2b9332901669a4c44c2e68"
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8ad6157367ba4be968c19850fd2ce6540e865ea542f52fd9a7f89b11bbb22423"
  end
    url "https://github.com/rust-lang/rustup/archive/refs/tags/1.29.2.tar.gz"
    sha256 "ba43980f0651730631174635a0e7764831e810be08a06ae53f9c0620caef019d"
    uses_from_macos "curl"
  end

  keg_only "it conflicts with rust"

  # HarmonyOS: the OHOS build environment doesn't provide cmake, which the
  # aws-lc-sys build path requires (upstream images have it preinstalled).
  depends_on "cmake" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "rust" => :build

  # HarmonyOS: the post-install hook (Patches/rustup/0003-ohos-post-install.patch)
  # uses patchelf to point the downloaded `cargo` at the Homebrew-provided
  # openssl@3/zlib-ng-compat libraries without affecting rustup itself.
  depends_on "patchelf" if OS.ohos?
  depends_on "xz"
  depends_on "zlib-ng-compat" if OS.ohos?

  on_linux do
    depends_on "openssl@4"
  end

  if OS.ohos?
    # Downloaded Rust toolchains use the OpenSSL 3 ABI. Rustup itself must not
    # link OpenSSL 3; the patchelf post-install hook points only the downloaded
    # cargo at this dependency.
    depends_on "openssl@3" => :no_linkage

    # ═══════════════════════════════════════════════════════════════════
    # OpenHarmony patches
    #
    # Problem: On HarmonyOS PC, the kernel refuses to exec/dlopen an ELF
    # without a .codesign section, so downloaded Rust toolchain binaries
    # must be code-signed after install.
    #
    #   0001: Vendored selfsign.rs (byte-identical to ohos-selfsign, kept in
    #         its own patch so it can be upgraded independently)
    #   0002: Adapt vendored selfsign.rs to an importable library
    #         (drop main(), export API)
    #   0003: Post-install toolchain hook (rpath, SSL_CERT_FILE wrapper,
    #         self-sign every ELF with the vendored selfsign)
    # ═══════════════════════════════════════════════════════════════════

    patch do
      file "Patches/rustup/0001-vendor-selfsign-rs.patch"
    end

    patch do
      file "Patches/rustup/0002-export-selfsign-lib.patch"
    end

    patch do
      file "Patches/rustup/0003-ohos-post-install.patch"
    end
  end

  # Test downloads a Rust toolchain
  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Work around superenv breaking aws-lc-sys `-O0` needed to build CPU Jitter RNG
    if OS.ohos?
      ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1"
      # Rustup itself uses the runtime OpenSSL 4 dependency; OpenSSL 3 is only
      # for the prebuilt toolchain installed through rustup.
      ENV["OPENSSL_DIR"] = formula_opt_prefix("openssl@4")
    end

    system "cargo", "install", *std_cargo_args(features: "no-self-update")

    # Upstream installs this binary as `rustup-init`, but Homebrew packages
    # `rustup` directly and should not provide a separate installer entrypoint.
    mv bin/"rustup-init", bin/"rustup"

    if OS.ohos?
      # Move the real binary to libexec and wrap bin/rustup to inject:
      #   RUSTUP_OVERRIDE_HOST_TRIPLE            -> force the ohos host triple so
      #                                             rustup pulls the ohos toolchain
      #   SSL_CERT_FILE                          -> use the openssl@4 cert.pem
      #   RUSTUP_OVERRIDE_UNIX_FALLBACK_SETTINGS -> default toolchain = stable
      #   RUSTUP_OHOS_RPATH                      -> rpath dirs for post-processing
      libexec_bin = libexec/"bin"
      libexec_bin.install bin/"rustup"

      rpath = [formula_opt_lib("openssl@3"), formula_opt_lib("zlib-ng-compat")].join(":")

      (bin/"rustup").write <<~EOS
        #!/bin/sh
        export RUSTUP_OVERRIDE_HOST_TRIPLE="${RUSTUP_OVERRIDE_HOST_TRIPLE:-aarch64-unknown-linux-ohos}"
        export SSL_CERT_FILE="${SSL_CERT_FILE:-#{HOMEBREW_PREFIX}/etc/openssl@4/cert.pem}"
        export RUSTUP_OVERRIDE_UNIX_FALLBACK_SETTINGS="${RUSTUP_OVERRIDE_UNIX_FALLBACK_SETTINGS:-#{pkgetc}/settings.toml}"
        export RUSTUP_OHOS_RPATH="#{rpath}"
        # Preserve argv[0]: bin/cargo, bin/rustc ... symlink to this wrapper, and
        # rustup dispatches as a proxy based on the invoked name.
        exec -a "$0" "#{libexec_bin}/rustup" "$@"
      EOS
      chmod 0755, bin/"rustup"
    end

    %w[cargo cargo-clippy cargo-fmt cargo-miri clippy-driver rls rust-analyzer
       rust-gdb rust-gdbgui rust-lldb rustc rustdoc rustfmt].each do |name|
      bin.install_symlink bin/"rustup" => name
    end

    (buildpath/"settings.toml").write <<~TOML
      default_toolchain = "stable"
    TOML
    pkgetc.install "settings.toml"
    unless OS.ohos?
      # Upstream sets the default-toolchain override via env wrappers; the custom
      # OHOS wrapper above already exports RUSTUP_OVERRIDE_UNIX_FALLBACK_SETTINGS.
      bin.env_script_all_files libexec/"bin", RUSTUP_OVERRIDE_UNIX_FALLBACK_SETTINGS: pkgetc/"settings.toml"
    end

    generate_completions_from_executable(libexec/"bin/rustup", "completions", shells: [:bash, :zsh, :fish, :pwsh])
    [:bash, :zsh].each do |shell|
      generate_completions_from_executable(
        libexec/"bin/rustup", "completions", shell.to_s, "cargo",
        shells: [shell], base_name: "cargo", shell_parameter_format: :none
      )
    end
  end

  post_install_steps do
    symlink "{{bin}}/rustup", "{{HOMEBREW_PREFIX}}/bin/rustup", overwrite: true
    symlink "{{bash_completion}}/rustup", "{{HOMEBREW_PREFIX}}/etc/bash_completion.d/rustup", overwrite: true
    symlink "{{zsh_completion}}/_rustup", "{{HOMEBREW_PREFIX}}/share/zsh/site-functions/_rustup", overwrite: true
    symlink "{{fish_completion}}/rustup.fish", "{{HOMEBREW_PREFIX}}/share/fish/vendor_completions.d/rustup.fish",
            overwrite: true
    symlink "{{pwsh_completion}}/_rustup.ps1", "{{HOMEBREW_PREFIX}}/share/pwsh/completions/_rustup.ps1",
            overwrite: true
    remove "{{HOMEBREW_PREFIX}}/bin/rustup-init", symlink_target_contains: "Cellar/rustup/"
    remove "{{HOMEBREW_PREFIX}}/bin/rustup-init", symlink_target_contains: "opt/rustup/"
  end

  def caveats
    <<~EOS
      To use rustup, ensure you have "$(brew --prefix rustup)/bin" in your $PATH:
        https://rust-lang.github.io/rustup/installation/already-installed-rust.html

      This formula no longer provides `rustup-init`.
    EOS
  end

  test do
    ENV["CARGO_HOME"] = testpath/".cargo"
    ENV["RUSTUP_HOME"] = testpath/".rustup"
    ENV.prepend_path "PATH", bin

    assert_match "stable", shell_output("#{bin}/rustup default")
    assert_match "stable", shell_output("#{bin}/rustc --version 2>&1")

    system bin/"cargo", "new", "--bin", "./app"
    cd "app" do
      system bin/"cargo", "fmt"
      system bin/"rustc", "src/main.rs"
      assert_equal "Hello, world!", shell_output("./main").chomp
      assert_empty shell_output("#{bin}/cargo clippy")
    end

    # Check that Homebrew only exposes the packaged `rustup` entrypoint.
    refute_path_exists bin/"rustup-init"

    # Check for stale symlinks.
    if OS.ohos?
      # Symlink the wrapper (not the real binary) so the OHOS environment
      # (host triple, rpath) is injected; otherwise rustup-init would
      # detect the GNU host triple and pull the wrong toolchain.
      testpath.install_symlink bin/"rustup" => "rustup-init"
    else
      testpath.install_symlink libexec/"bin/rustup" => "rustup-init"
    end
    system testpath/"rustup-init", "-y"
    bins = bin.glob("*").to_set(&:basename)
    expected = testpath.glob(".cargo/bin/*").to_set(&:basename)
    assert (extra = bins - expected).empty?, "Symlinks need to be removed: #{extra.join(",")}"
    assert (missing = expected - bins).empty?, "Symlinks need to be added: #{missing.join(",")}"
  end
end
