class Prek < Formula
  desc "Fast Git hook manager written in Rust, drop-in alternative to pre-commit"
  homepage "https://prek.j178.dev/"
  url "https://github.com/j178/prek/archive/refs/tags/v0.5.11.tar.gz"
  sha256 "1dbafca264151131170d86f1b36e642797469dbf0ec98d77f1110c65f1aa0eed"
  license "MIT"
  head "https://github.com/j178/prek.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4d9abb73485b0b9077ebe708973dd6f86f79eef795acab1ad053f781c7cfb4c2"
  end

  depends_on "rust" => :build

  # HarmonyOS: reqwest pulls in rustls, whose default crypto provider aws-lc-rs
  # only builds through CMake, which the OHOS build environment does not ship.
  depends_on "cmake" => :build if OS.ohos?

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    ENV["PREK_COMMIT_HASH"] = ENV["PREK_COMMIT_SHORT_HASH"] = tap.user
    ENV["PREK_COMMIT_DATE"] = time.strftime("%F")
    # HarmonyOS: aws-lc-sys' vendored jitterentropy must be compiled with -O0,
    # but the OHOS superenv compiler shim forces its own optimization level.
    # Opt out of that optional entropy source instead of relaxing the shim.
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?
    system "cargo", "install", *std_cargo_args(path: "crates/prek")
    generate_completions_from_executable(bin/"prek", shell_parameter_format: :clap)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/prek --version")

    output = shell_output("#{bin}/prek sample-config")
    assert_match "See https://prek.j178.dev for more information", output
  end
end
