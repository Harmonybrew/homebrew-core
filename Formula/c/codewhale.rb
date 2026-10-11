class Codewhale < Formula
  desc "Local-first agent harness for DeepSeek V4 and open models"
  homepage "https://github.com/Hmbown/CodeWhale"
  url "https://github.com/Hmbown/CodeWhale/archive/refs/tags/v0.10.1.tar.gz"
  sha256 "0b7e025ce1c2c916a089e44bb29ada7239e2153344cce42508ff7534195776ab"
  license "MIT"
  head "https://github.com/Hmbown/CodeWhale.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a643169f205e10d8f8c84218aab1657b460b150b512d22303db56bfa5e7ecf8d"
  end

  # HarmonyOS: aws-lc-sys (pulled in by jsonwebtoken's aws_lc_rs backend)
  # only builds OHOS targets through its CMake builder, which the OHOS image
  # doesn't provide (upstream images have cmake preinstalled).
  depends_on "cmake" => :build if OS.ohos?
  depends_on "pkgconf" => :build if OS.ohos?
  depends_on "rust" => :build

  def install
    if OS.ohos?
      # rquickjs-sys doesn't ship pre-built bindings for aarch64-unknown-linux-ohos.
      # Enable the bindgen feature so bindings are generated at build time.
      # The feature propagates: rquickjs/bindgen → rquickjs-core/bindgen → rquickjs-sys/bindgen.
      inreplace "Cargo.toml",
                'rquickjs = { version = "0.14", features = ["futures"] }',
                'rquickjs = { version = "0.14", features = ["futures", "bindgen"] }'

      # aws-lc-sys locates the OHOS CMake toolchain through OHOS_SDK_NATIVE.
      # Its vendored jitterentropy needs -O0, which the OHOS superenv shim
      # overrides, so opt out instead of building it at -O0.
      ENV["OHOS_SDK_NATIVE"] = "/opt/ohos-sdk/ohos/native"
      ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1"

      # std_cargo_args hardcodes --locked, which would reject the Cargo.toml
      # change above.  Build args manually without --locked.
      cargo_args = ["--jobs", ENV.make_jobs.to_s, "--root=#{prefix}"]

      system "cargo", "install", *cargo_args, "--path=crates/cli"
    else
      system "cargo", "install", *std_cargo_args(path: "crates/cli")
    end
  end

  test do
    assert_match "codewhale", shell_output("#{bin}/codewhale --version 2>&1")
  end
end
