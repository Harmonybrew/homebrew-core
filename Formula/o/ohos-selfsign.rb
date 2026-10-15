class OhosSelfsign < Formula
  desc "Lightweight OpenHarmony binary self-signing tool"
  homepage "https://github.com/hqzing/ohos-selfsign"
  url "https://github.com/hqzing/ohos-selfsign/archive/refs/tags/v3.1.1.tar.gz"
  sha256 "f784f201b23dd8446edefdbccfd1a284a43af4fc23895674c28232fd62b1bb5f"
  license "0BSD"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "dec14fa294079f6f1a477071ebc5db82647899243b7175ac72c3c9a6ffd14e43"
  end

  def install
    system ENV.cc, "selfsign.c", "-o", "selfsign"
    bin.install "selfsign"
  end

  test do
    (testpath/"test.c").write <<~C
      int main() { return 0; }
    C
    system ENV.cc, "test.c", "-o", "test"
    system bin/"selfsign", "test"
    assert_match "already has a .codesign section", shell_output("#{bin}/selfsign test 2>&1", 3)
    system bin/"selfsign", "--force", "test"
    assert_match "strip ok", shell_output("#{bin}/selfsign --strip test 2>&1")
  end
end
