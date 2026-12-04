class CargoBinutils < Formula
  desc "Cargo subcommands to invoke the LLVM tools shipped with the Rust toolchain"
  homepage "https://github.com/rust-embedded/cargo-binutils"
  # missing github tag, use crate url instead
  # upstream issue, https://github.com/rust-embedded/cargo-binutils/issues/163
  url "https://static.crates.io/crates/cargo-binutils/cargo-binutils-0.4.0.crate"
  sha256 "1656b16634e00e0b9f55bebc83f2c6f021cead99cb08aec52a7b9395563674b8"
  license any_of: ["Apache-2.0", "MIT"]
  head "https://github.com/rust-embedded/cargo-binutils.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7f0c15437da17da3a3bdcc508607ff336f895d96b4d02a9f2ba536d23861dd4e"
  end

  depends_on "rust" => :build
  # Rust does not publish the llvm-tools component for OHOS hosts, so the
  # rustup-based test below cannot work there.
  depends_on "rustup" => :test unless OS.ohos?

  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    if OS.ohos?
      # cargo-binutils proxies the LLVM tools from the toolchain's llvm-tools
      # component, which Rust does not publish for OHOS hosts. Check that every
      # installed cargo subcommand starts and reports its version instead.
      %w[cargo-cov cargo-nm cargo-objcopy cargo-objdump cargo-profdata cargo-readobj
         cargo-size cargo-strip].each do |cmd|
        assert_match version.to_s, shell_output("#{bin}/#{cmd} --version")
      end
    else
      # Show that we can use a different toolchain than the one provided by the `rust` formula.
      # https://github.com/Homebrew/homebrew-core/pull/134074#pullrequestreview-1484979359
      ENV.prepend_path "PATH", formula_opt_bin("rustup")
      system "rustup", "set", "profile", "minimal"
      system "rustup", "default", "beta"
      system "rustup", "component", "add", "llvm-tools-preview"

      crate = testpath/"demo-crate"
      mkdir crate do
        (crate/"src/main.rs").write <<~RUST
          fn main() {
            println!("Hello BrewTestBot!");
          }
        RUST
        (crate/"Cargo.toml").write <<~TOML
          [package]
          name = "demo-crate"
          version = "0.1.0"
          edition = "2021"
          license = "MIT"

          [profile.release]
          debug = true
        TOML

        expected = if OS.mac?
          "__TEXT\t__DATA\t__OBJC\tothers\tdec\thex"
        else
          "text\t   data\t    bss\t    dec\t    hex"
        end
        assert_match expected, shell_output("cargo size --release")

        expected = if OS.mac?
          "T _main"
        else
          "T main"
        end
        assert_match expected, shell_output("cargo nm --release")
      end
    end
  end
end
