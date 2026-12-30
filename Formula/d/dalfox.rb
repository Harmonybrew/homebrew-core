class Dalfox < Formula
  desc "XSS scanner and utility focused on automation"
  homepage "https://dalfox.hahwul.com"
  url "https://github.com/hahwul/dalfox/archive/refs/tags/v3.4.0.tar.gz"
  sha256 "52403695812c933e4f266e18fe41a76ff587ad8d432a5d893abbd8d8242d8fcd"
  license "MIT"
  head "https://github.com/hahwul/dalfox.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4510b38fc9fe5f433c86771b33bb83b07a1ef0fe79a0fd5781116909e1524299"
  end

  # The OHOS build environment doesn't provide cmake, which the aws-lc-sys
  # build path requires.
  depends_on "cmake" => :build if OS.ohos?
  depends_on "rust" => :build

  def install
    # OHOS: superenv overrides the `-O0` that aws-lc-sys' CPU Jitter RNG
    # needs, so opt out of building that entropy source.
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?
    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/dalfox -V 2>&1")

    url = "https://pentest-ground.com:4280/vulnerabilities/xss_r/"
    output = shell_output("#{bin}/dalfox scan \"#{url}\" 2>&1", 1)
    assert_match "scan completed", output
  end
end
