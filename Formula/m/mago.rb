class Mago < Formula
  desc "Toolchain for PHP to help developers write better code"
  homepage "https://github.com/carthage-software/mago"
  url "https://github.com/carthage-software/mago/releases/download/1.72.1/source-code.tar.gz"
  sha256 "0ba112d46194981d38212e2b5397cc641877f881618d520c7846e9204e8f28b2"
  license any_of: ["Apache-2.0", "MIT"]

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "89264747e841a820fffd74b1ef5bacc365f287b8775af02d0e4139593a5319ae"
  end

  # aws-lc-sys requires CMake when building for OpenHarmony.
  depends_on "cmake" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    if OS.ohos?
      # aws-lc-sys only builds OpenHarmony through CMake and locates the OHOS
      # toolchain through the SDK's native directory. Its vendored jitterentropy
      # requires -O0, which superenv overrides, so disable it.
      ENV["OHOS_SDK_NATIVE"] = "/opt/ohos-sdk/ohos/native"
      ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1"
    end

    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/mago --version")

    (testpath/"example.php").write("<?php echo 'Hello, Mago!';")
    output = shell_output("#{bin}/mago lint . 2>&1")
    assert_match "Missing `declare(strict_types=1);` statement at the beginning of the file", output

    (testpath/"unformatted.php").write("<?php echo 'Unformatted';?>")
    system bin/"mago", "fmt"
    assert_match "<?php echo 'Unformatted';?>", (testpath/"unformatted.php").read
  end
end
