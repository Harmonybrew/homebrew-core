class Wasmer < Formula
  desc "Universal WebAssembly Runtime"
  homepage "https://wasmer.io"
  url "https://github.com/wasmerio/wasmer.git",
    tag:      "v7.6.0",
    revision: "5684dea91d0d2d70d13ba667b77dcb2ff5ea123c"
  license "MIT"
  head "https://github.com/wasmerio/wasmer.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f4943a9f37fcc20f7e9c8dd8dd9d63f1750d309b9d8e727c207c123dfcab772f"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on "wabt" => :build

  on_linux do
    depends_on "libxkbcommon"
  end

  if OS.ohos?
    # Wild's perf-event dependency lacks OHOS ioctl bindings. Disable the
    # optional static-artifact linker on OHOS and keep the JIT backends.
    patch do
      file "Patches/wasmer/0001-disable-libwild-on-ohos.patch"
    end
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # superenv appends -O3 to C compiler invocations, overriding the -O0 that
    # aws-lc-sys requires for its CPU Jitter RNG. Use the OS entropy source on
    # OHOS instead of building jitterentropy.
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?

    system "cargo", "install", *std_cargo_args(path: "lib/cli", features: "cranelift")

    generate_completions_from_executable(bin/"wasmer", "gen-completions")
  end

  test do
    wasm = ["0061736d0100000001070160027f7f017f030201000707010373756d00000a09010700200020016a0b"].pack("H*")
    (testpath/"sum.wasm").write(wasm)
    assert_equal "3\n",
      shell_output("#{bin}/wasmer run #{testpath}/sum.wasm --invoke sum 1 2")
  end
end
