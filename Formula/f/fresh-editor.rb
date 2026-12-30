class FreshEditor < Formula
  desc "Text editor for your terminal: easy, powerful and fast"
  homepage "https://sinelaw.github.io/fresh/"
  url "https://github.com/sinelaw/fresh/archive/refs/tags/v0.5.13.tar.gz"
  sha256 "a14a1d122f0fafe461ec3946b37629fbe318593c6598b4f7d3dba80aafd3b1cc"
  license "GPL-3.0-or-later"
  revision 1

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "521873810ddbaca27014edd8bc82962da6e398633e695ed30e3c21cbba6984af"
  end

  # OHOS builds get libclang from the OHOS SDK instead of the macOS-provided LLVM.
  depends_on "ohos-sdk-native" => :build if OS.ohos?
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
    ENV["LIBCLANG_PATH"] = formula_opt_prefix("ohos-sdk-native")/"llvm/lib" if OS.ohos?

    system "cargo", "install", *std_cargo_args(path: "crates/fresh-editor")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/fresh --version")
    assert_equal "high-contrast", JSON.parse(shell_output("#{bin}/fresh --dump-config"))["theme"]
  end
end
