class Chainsaw < Formula
  desc "Rapidly Search and Hunt through Windows Forensic Artefacts"
  homepage "https://github.com/WithSecureLabs/chainsaw"
  url "https://github.com/WithSecureLabs/chainsaw/archive/refs/tags/v2.17.1.tar.gz"
  sha256 "62b6a7a624400f9d038f784ce67d894c033bac9ff9279e658ea960623cb38502"
  license "GPL-3.0-only"
  head "https://github.com/WithSecureLabs/chainsaw.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "808c160a8168b3878927dcfc4f0af4e610183bb71dfa7c0ad87f3ca1e429ee05"
  end

  depends_on "rust" => :build

  # Upstream pulls the macOS-provided LLVM for libclang. Our OHOS build has never
  # needed it, so keep it off the OHOS dependency set.
  uses_from_macos "llvm" => :build unless OS.ohos? # for libclang

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    mkdir "chainsaw" do
      output = shell_output("#{bin}/chainsaw lint --kind chainsaw . 2>&1")
      assert_match "Validated 0 detection rules out of 0", output

      output = shell_output("#{bin}/chainsaw dump --json . 2>&1", 1)
      assert_match "Dumping the contents of forensic artefact", output
    end

    assert_match version.to_s, shell_output("#{bin}/chainsaw --version")
  end
end
