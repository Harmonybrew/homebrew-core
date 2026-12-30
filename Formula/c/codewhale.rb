class Codewhale < Formula
  desc "Local-first agent harness for DeepSeek V4 and open models"
  homepage "https://github.com/Hmbown/CodeWhale"
  url "https://github.com/Hmbown/CodeWhale/archive/refs/tags/v0.10.5.tar.gz"
  sha256 "0054bc1e0cd0380e1d84a2176010e81dc8442a789601efe9bda20303c23b6d83"
  license "MIT"
  revision 1
  head "https://github.com/Hmbown/CodeWhale.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5bd36b76d1b1f579bb1bba61d776c5f4368e7d2b2db2b4919fb1d0da069e628f"
  end

  # OHOS: aws-lc-sys (pulled in by jsonwebtoken's aws_lc_rs backend)
  # only builds OHOS targets through its CMake builder, which the OHOS image
  # doesn't provide.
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

      # Work around superenv breaking aws-lc-sys `-O0` needed to build CPU Jitter RNG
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
