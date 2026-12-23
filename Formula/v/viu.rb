class Viu < Formula
  desc "Simple terminal image viewer written in Rust"
  homepage "https://github.com/atanunq/viu"
  url "https://github.com/atanunq/viu/archive/refs/tags/v1.8.0.tar.gz"
  sha256 "4edb8a699533eee0bb2f17ee96d276c43d144ec5b5a3a16c726acaa31d828886"
  license "MIT"
  head "https://github.com/atanunq/viu.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "25ecb7d5a6b2184a69b4d6db84e10a72ca470a15f614d2c00fe0a0b56355ece1"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    expected_output = "\e[0m\e[38;5;202m▀\e[0m"
    if OS.ohos?
      # The test sandbox exposes a zero-sized /dev/tty, so pass an explicit width
      # to avoid viu sizing the image from terminal dimensions.
      output = shell_output("#{bin}/viu --blocks --width 1 #{test_fixtures("test.jpg")}").chomp
    else
      output = shell_output("#{bin}/viu --blocks #{test_fixtures("test.jpg")}").chomp
    end
    assert_equal expected_output, output
  end
end
