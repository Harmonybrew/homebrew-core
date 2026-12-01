class SequoiaSq < Formula
  desc "Sequoia-PGP command-line tool"
  homepage "https://sequoia-pgp.org"
  url "https://static.crates.io/crates/sequoia-sq/sequoia-sq-1.5.1.crate"
  sha256 "4595a9049928871805149af80f27311fa7c735e3dfe53c91f738e04cddf195f1"
  license "LGPL-2.0-or-later"
  head "https://gitlab.com/sequoia-pgp/sequoia-sq.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "bfcfb3d62e6798942992afe2e50b7c5b281bd14da5755be0da9afc1412c76b42"
  end

  depends_on "capnp" => :build
  # OHOS build environment doesn't provide cmake, which aws-lc-sys requires
  # because it cannot use prebuilt bindings for aarch64-unknown-linux-ohos.
  depends_on "cmake" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "rust" => :build

  depends_on "openssl@4"

  # Upstream pulls the macOS-provided LLVM for libclang. Our OHOS build has never
  # needed it, so keep it off the OHOS dependency set.
  uses_from_macos "llvm" => :build unless OS.ohos? # for libclang (bindgen)
  uses_from_macos "bzip2"
  uses_from_macos "sqlite"

  conflicts_with "sq", "squirrel-lang", because: "both install `sq` binaries"

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Work around superenv breaking aws-lc-sys `-O0` needed to build CPU Jitter RNG
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?

    ENV["OPENSSL_DIR"] = formula_opt_prefix("openssl@4")
    ENV["ASSET_OUT_DIR"] = buildpath

    path = build.head? ? "tool" : "."
    system "cargo", "install", "--no-default-features", *std_cargo_args(features: "crypto-openssl", path:)
    man1.install Dir["man-pages/*.1"]

    bash_completion.install "shell-completions/sq.bash" => "sq"
    zsh_completion.install "shell-completions/_sq"
    fish_completion.install "shell-completions/sq.fish"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/sq version 2>&1")

    output = pipe_output("#{bin}/sq packet armor", test_fixtures("test.gif").read, 0)
    assert_match "R0lGODdhAQABAPAAAAAAAAAAACwAAAAAAQABAAACAkQBADs=", output
  end
end
