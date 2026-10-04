class Binwalk < Formula
  desc "Searches a binary image for embedded files and executable code"
  homepage "https://github.com/ReFirmLabs/binwalk"
  url "https://github.com/ReFirmLabs/binwalk/archive/refs/tags/v3.1.0.tar.gz"
  sha256 "06f595719417b70a592580258ed980237892eadc198e02363201abe6ca59e49a"
  license "MIT"
  head "https://github.com/ReFirmLabs/binwalk.git", branch: "master"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "85adb75777da77db6d90a305c3c0c37608529051d854b1f2d4e0fe430f9ce31f"
  end

  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  # Upstream now backports binwalk's "switch to 7zip" change and therefore
  # depends on `sevenzip` (for `7zz`). We do not carry that patch, so unpatched
  # 3.1.0 still shells out to `7z` provided by p7zip.
  depends_on "p7zip"

  uses_from_macos "bzip2"
  uses_from_macos "xz"

  on_linux do
    depends_on "fontconfig"
    depends_on "freetype"
  end

  pypi_packages exclude_packages: ["numpy", "pillow"],
                extra_packages:   %w[capstone gnupg matplotlib pycryptodome]

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    touch "binwalk.test"
    system bin/"binwalk", "binwalk.test"
  end
end
