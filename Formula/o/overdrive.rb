class Overdrive < Formula
  desc "Bash script to download mp3s from the OverDrive audiobook service"
  homepage "https://github.com/chbrown/overdrive"
  url "https://github.com/chbrown/overdrive/archive/refs/tags/2.4.1.tar.gz"
  sha256 "accc3ec4dab889f6bc003970be102ca7c85290b6516f71c8394e61946fb28860"
  license "MIT"
  revision 1
  head "https://github.com/chbrown/overdrive.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d3c74dd30e745fc131d5830daba77be7d715b104b31e0741914ecf0b4f71ab96"
  end

  uses_from_macos "libxml2" # for xmllint
  # Harmonybrew/OHOS resolves OpenSSL from the versioned openssl@4 formula (see on_linux),
  # so only take upstream's system-OpenSSL dependency on non-OHOS platforms.
  uses_from_macos "openssl" unless OS.ohos? # for openssl (non keg-only)

  on_linux do
    # Harmonybrew: OHOS has no system OpenSSL, so depend on the keg-only formula.
    depends_on "openssl@4" if OS.ohos?
    depends_on "util-linux" # for uuidgen
  end

  deny_network_access!

  def install
    bin.install "overdrive.sh" => "overdrive"
  end

  test do
    # A full run would require an authentic file, which can only be used once
    assert_match "Specified media file does not exist",
      shell_output("#{bin}/overdrive download fake_file.odm 2>&1", 2)
  end
end
