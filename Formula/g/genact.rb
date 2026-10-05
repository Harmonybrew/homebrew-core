class Genact < Formula
  desc "Nonsense activity generator"
  homepage "https://svenstaro.github.io/genact/"
  url "https://github.com/svenstaro/genact/archive/refs/tags/v1.5.1.tar.gz"
  sha256 "07d62d0c7a41e83bf4ab8b76a1c0754556697faf5aa023b4e34906ff52323a7d"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "9e4a83fe4f9b4ebbdd6b1769cff47569d12e8064265ddec5da8a8042ee995582"
  end

  depends_on "rust" => :build

  def install
    system "cargo", "install", *std_cargo_args
    generate_completions_from_executable(bin/"genact", "--print-completions")
  end

  test do
    assert_match "Available modules:", shell_output("#{bin}/genact --list-modules")
  end
end
