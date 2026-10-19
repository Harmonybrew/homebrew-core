class Mago < Formula
  desc "Toolchain for PHP to help developers write better code"
  homepage "https://github.com/carthage-software/mago"
  url "https://github.com/carthage-software/mago/releases/download/1.58.2/source-code.tar.gz"
  sha256 "1e8dadc60705fd4cced53a186365a19d20d5acb16c456bdf880bb430db4e845d"
  license any_of: ["Apache-2.0", "MIT"]

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2df029c8aefd4051140f46405d9ba774e999380f2105a74cf4f25e3782cbc683"
  end

  depends_on "pkgconf" => :build
  depends_on "rust" => :build

  # OpenHarmony still needs OpenSSL to build (upstream dropped this dependency).
  depends_on "openssl@4" if OS.ohos?

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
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
