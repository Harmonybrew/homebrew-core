class Codewhale < Formula
  desc "Local-first agent harness for DeepSeek V4 and open models"
  homepage "https://github.com/Hmbown/CodeWhale"
  url "https://github.com/Hmbown/CodeWhale/archive/refs/tags/v0.10.0.tar.gz"
  sha256 "768bbe90810917d4a989844ff26133412a5c67c6a6b76b334d378de44a936965"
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

  depends_on "rust" => :build

  def install
    if OS.ohos?
      # rquickjs-sys doesn't ship pre-built bindings for aarch64-unknown-linux-ohos.
      # Enable the bindgen feature so bindings are generated at build time.
      # The feature propagates: rquickjs/bindgen → rquickjs-core/bindgen → rquickjs-sys/bindgen.
      inreplace "Cargo.toml",
                'rquickjs = { version = "0.12", features = ["futures"] }',
                'rquickjs = { version = "0.12", features = ["futures", "bindgen"] }'

      # std_cargo_args hardcodes --locked, which would reject the Cargo.toml
      # change above.  Build args manually without --locked.
      cargo_args = ["--jobs", ENV.make_jobs.to_s, "--root=#{prefix}"]

      system "cargo", "install", *cargo_args, "--path=crates/cli"
      system "cargo", "install", *cargo_args, "--path=crates/tui"
    else
      system "cargo", "install", *std_cargo_args(path: "crates/cli")
      system "cargo", "install", *std_cargo_args(path: "crates/tui")
    end
  end

  test do
    assert_match "codewhale", shell_output("#{bin}/codewhale --version 2>&1")
  end
end
