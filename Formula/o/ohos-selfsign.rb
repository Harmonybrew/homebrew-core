class OhosSelfsign < Formula
  desc "Lightweight OpenHarmony binary self-signing tool"
  homepage "https://github.com/hqzing/ohos-selfsign"
  url "https://github.com/hqzing/ohos-selfsign/archive/refs/tags/v3.1.0.tar.gz"
  sha256 "ad2ab276874e1165b8d9685866890608ce0e9c4c3a23ba96669e9be202e4f530"
  license "0BSD"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "acc4e5c519f5846153b2b7ae81ececfcb784a2756730fa9a9c843d82c9742401"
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
