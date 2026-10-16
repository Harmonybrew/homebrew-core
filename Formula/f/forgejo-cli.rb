class ForgejoCli < Formula
  desc "CLI tool for interacting with Forgejo"
  homepage "https://codeberg.org/forgejo-contrib/forgejo-cli"
  url "https://static.crates.io/crates/forgejo-cli/forgejo-cli-0.7.0.crate"
  sha256 "a5c2eb931ed0c208ee432601850968158fbb1963a57313192db881e082060c46"
  license any_of: ["Apache-2.0", "MIT"]
  head "https://codeberg.org/forgejo-contrib/forgejo-cli.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "746522cf0ab9da4819ac0cad360b23621431f6137434e5ff8eee341bc5765e6f"
  end

  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on "openssl@4"

  # Harmonybrew: rustls pulls in aws-lc-sys, which can only build OHOS targets
  # through a CMake-driven OHOS toolchain, so cmake is required on OHOS. Linux
  # builds keep their preinstalled toolchain and are unaffected.
  depends_on "cmake" => :build if OS.ohos?

  on_linux do
    depends_on "zlib-ng-compat"
  end

  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Harmonybrew: aws-lc-sys only builds OHOS targets through CMake and looks
    # for the OHOS toolchain file under the SDK's native directory.
    ENV["OHOS_SDK_NATIVE"] = "/opt/ohos-sdk/ohos/native" if OS.ohos?

    system "cargo", "install", *std_cargo_args

    generate_completions_from_executable(bin/"fj", "completion")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/fj version")

    assert_match "Beyond coding. We forge.", shell_output("#{bin}/fj repo view codeberg.org/forgejo/forgejo")
  end
end
