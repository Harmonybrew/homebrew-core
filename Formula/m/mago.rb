class Mago < Formula
  desc "Toolchain for PHP to help developers write better code"
  homepage "https://github.com/carthage-software/mago"
  url "https://github.com/carthage-software/mago/releases/download/1.68.0/source-code.tar.gz"
  sha256 "d3a0d2a3d1ac953341798657259315f15b929446cc39b89383ba10b23819f05e"
  license any_of: ["Apache-2.0", "MIT"]

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "21172ac19c59520eb408e90356615c9402a61939ca0249ad10f5540ca58ddc0a"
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
