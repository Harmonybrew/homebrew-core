class Rbw < Formula
  desc "Unofficial Bitwarden CLI client"
  homepage "https://git.tozt.net/rbw"
  url "https://github.com/doy/rbw/archive/refs/tags/1.15.0.tar.gz"
  sha256 "660cfa4c727711665bef060046c28dd3924ca1e490fdc058d90d35372b2d2cf6"
  license "MIT"
  head "https://github.com/doy/rbw.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d5ca0df9a88446f1ba6d047bfc93bdbaf27b35b5d09845256691758a2079274c"
  end

  depends_on "rust" => :build
  depends_on "pinentry"

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args

    generate_completions_from_executable(bin/"rbw", "gen-completions")
  end

  test do
    expected = "ERROR: Before using rbw"
    output = shell_output("#{bin}/rbw ls 2>&1 > /dev/null", 1).each_line.first.strip
    assert_match expected, output
  end
end
