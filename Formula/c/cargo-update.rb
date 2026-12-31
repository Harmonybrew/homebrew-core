class CargoUpdate < Formula
  desc "Cargo subcommand for checking and applying updates to installed executables"
  homepage "https://github.com/nabijaczleweli/cargo-update"
  url "https://github.com/nabijaczleweli/cargo-update/archive/refs/tags/v22.1.8.tar.gz"
  sha256 "56bbbc1f8591ded2f650b8c33216df1d4cd98122a3103ae41678278e9fa242d2"
  license "MIT"
  revision 1
  head "https://github.com/nabijaczleweli/cargo-update.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "643d145160b44d161765b4f74a9a319d5b39716d2117c92cb81fa9f39f49cf38"
  end

  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on "rustup" => :test

  depends_on "libgit2"
  depends_on "libssh2"
  depends_on "openssl@4"

  uses_from_macos "curl"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  # Support libgit2 2.0
  patch do
    url "https://github.com/nabijaczleweli/cargo-update/commit/c11b49cff789241dfa76cf4174e3e349aec3743a.patch?full_index=1"
    sha256 "7e60d61d9158b61f2975fe182157d3cdfd41f9436601b92cc2f2b9c792b8b00c"
    type :unofficial
    resolves "https://github.com/nabijaczleweli/cargo-update/pull/357"
  end

  # The test downloads the beta toolchain using rustup.
  allow_network_access! :test

  def fetch
    # The release does not include a `Cargo.lock`.
    system "cargo", "generate-lockfile"
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    ENV["LIBGIT2_NO_VENDOR"] = "1"
    ENV["LIBSSH2_SYS_USE_PKG_CONFIG"] = "1"
    # Ensure the correct `openssl` will be picked up.
    ENV["OPENSSL_DIR"] = formula_opt_prefix("openssl@4")

    system "cargo", "install", *std_cargo_args
  end

  test do
    # `cargo-update` fails if `CARGO_HOME` does not exist.
    ENV["CARGO_INSTALL_ROOT"] = testpath

    # Show that we can use a different toolchain than the one provided by the `rust` formula.
    # https://github.com/Homebrew/homebrew-core/pull/134074#pullrequestreview-1484979359
    ENV.prepend_path "PATH", formula_opt_bin("rustup")
    system "rustup", "set", "profile", "minimal"
    system "rustup", "default", "beta"

    assert_match version.to_s, shell_output("cargo install-update --version")

    output = shell_output("cargo install-update -a")
    assert_match "No packages need updating", output
  end
end
