class Reg < Formula
  desc "Docker registry v2 command-line client"
  # original homepage is down `https://r.j3ss.co`
  homepage "https://github.com/genuinetools/reg"
  url "https://github.com/genuinetools/reg/archive/refs/tags/v0.16.1.tar.gz"
  sha256 "b65787bff71bff21f21adc933799e70aa9b868d19b1e64f8fd24ebdc19058430"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2d84ff1233546d9d2d22d1b7ab2c154d30783b3ce5e147ec6c4cf022085f6b12"
  end

  deprecate! date: "2026-08-23", because: :unmaintained
  disable! date: "2027-08-23", because: :unmaintained

  depends_on "go" => :build

  # Failing on Intel macOS with Go 1.27 due to outdated golang.org/x/sys dependency
  on_macos do
    depends_on arch: :arm64
  end

  def install
    system "go", "build", *std_go_args
  end

  test do
    assert_match "buster", shell_output("#{bin}/reg tags debian")
  end
end
