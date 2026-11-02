class Diskonaut < Formula
  desc "Terminal visual disk space navigator"
  homepage "https://github.com/imsnif/diskonaut"
  url "https://github.com/imsnif/diskonaut/archive/refs/tags/0.11.0.tar.gz"
  sha256 "355367dbc6119743d88bfffaa57ad4f308596165a57acc2694da1277c3025928"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "695bee0b877a5f4aaca2478b06b09f4989bf6c5a5dedbef58e6abd11fa6c9dca"
  end

  depends_on "rust" => :build

  deny_network_access!

  if OS.ohos?
    # OHOS is a musl-based target. libc 0.2.71 predates OHOS support and nix
    # 0.17 does not build against the OHOS libc definitions, so use the newer
    # libc/nix releases that carry the required target support.
    patch do
      file "Patches/diskonaut/0001-support-ohos.patch"
    end
  end

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    output = pipe_output(bin/"diskonaut", shell_output("ls"), 2)
    assert_match "Error: IO-error occurred", output

    assert_match "diskonaut #{version}", shell_output("#{bin}/diskonaut --version")
  end
end
