class Prek < Formula
  desc "Fast Git hook manager written in Rust, drop-in alternative to pre-commit"
  homepage "https://prek.j178.dev/"
  url "https://github.com/j178/prek/archive/refs/tags/v0.5.10.tar.gz"
  sha256 "596e702c00a25a19dc25d7734ba56922ed6857252fc474a787fe271d0d42d4ec"
  license "MIT"
  head "https://github.com/j178/prek.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b98fffb0acd9064b5b447cc1f672fef6b2f8479dc3a6692cf9e64c1efca8aaf5"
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
