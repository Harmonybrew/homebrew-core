class WasmPack < Formula
  desc "Your favorite rust -> wasm workflow tool!"
  homepage "https://wasm-bindgen.github.io/wasm-pack/"
  url "https://github.com/wasm-bindgen/wasm-pack/archive/refs/tags/v0.15.1.tar.gz"
  sha256 "5e72eb8eb73091ef6376d1a9d2b33a45e727970f29c75664b4a969cb437fccb2"
  license any_of: ["Apache-2.0", "MIT"]
  head "https://github.com/wasm-bindgen/wasm-pack.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b47fcee352280e215f23fa08dbc0e5203aefa4a569af9dabeb22e3195f10d4fb"
  end

  depends_on "cmake" => :build
  depends_on "rust" => :build

  # OpenHarmony: wasm-pack downloads glibc helper binaries that cannot run on
  # musl, so use the source-built cargo-generate formula for `wasm-pack new`.
  depends_on "cargo-generate" => :test if OS.ohos?
  depends_on "rustup" => :test

  # OpenHarmony: use the native binaryen and wasm-bindgen formulae instead of
  # downloading glibc builds during `wasm-pack build`.
  depends_on "binaryen" if OS.ohos?
  depends_on "wasm-bindgen" if OS.ohos?

  if OS.ohos?
    patch do
      file "Patches/wasm-pack/0001-ohos-build-helper-tools-from-source.patch"
    end
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match "wasm-pack #{version}", shell_output("#{bin}/wasm-pack --version")

    ENV.prepend_path "PATH", formula_opt_bin("rustup")
    system "rustup", "set", "profile", "minimal"
    system "rustup", "default", "stable"

    # Prevent Homebrew/CI AArch64 CPU features from bleeding into wasm32 builds
    ENV.delete "RUSTFLAGS"
    ENV.delete "CARGO_ENCODED_RUSTFLAGS"

    # Explicitly enable reference-types to resolve "failed to find intrinsics" error
    ENV.append_to_rustflags "-C target-feature=+reference-types"

    # OpenHarmony: cargo-generate aborts when USER is not set in the test sandbox.
    ENV["USER"] ||= "brew" if OS.ohos?

    system bin/"wasm-pack", "new", "hello-wasm"
    system bin/"wasm-pack", "build", "hello-wasm"
    assert_path_exists testpath/"hello-wasm/pkg/hello_wasm_bg.wasm"
  end
end
