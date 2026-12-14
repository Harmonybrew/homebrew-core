class FreshEditor < Formula
  desc "Text editor for your terminal: easy, powerful and fast"
  homepage "https://sinelaw.github.io/fresh/"
  url "https://github.com/sinelaw/fresh/archive/refs/tags/v0.5.11.tar.gz"
  sha256 "b4cdf4fa892cff195991c53c80a04ee22f1b705959a9cbcbee6ea21446d7b173"
  license "GPL-3.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4b262f05bb6560152ee718b414d97933a51d9f078d10c00c8c5e346cda296017"
  end

  # OHOS builds get libclang from the OHOS SDK instead of the macOS-provided LLVM.
  depends_on "ohos-sdk" => :build if OS.ohos?
  depends_on "rust" => :build

  uses_from_macos "llvm" => :build unless OS.ohos? # for libclang to build rquickjs-sys

  if OS.ohos?
    # rquickjs-sys has no pre-generated bindings for OHOS (aarch64-unknown-linux-ohos),
    # so we enable the `bindgen` feature to generate them at build time.
    patch do
      file "Patches/fresh-editor/fresh-editor-ohos-bindgen.patch"
    end
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # rquickjs-sys bindgen needs the OHOS SDK's libclang.
    ENV["LIBCLANG_PATH"] = Formula["ohos-sdk"].opt_prefix/"native/llvm/lib" if OS.ohos?

    system "cargo", "install", *std_cargo_args(path: "crates/fresh-editor")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/fresh --version")
    assert_equal "high-contrast", JSON.parse(shell_output("#{bin}/fresh --dump-config"))["theme"]
  end
end
