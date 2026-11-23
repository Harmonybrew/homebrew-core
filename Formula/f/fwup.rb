class Fwup < Formula
  desc "Configurable embedded Linux firmware update creator and runner"
  homepage "https://github.com/fwup-home/fwup"
  url "https://github.com/fwup-home/fwup/releases/download/v1.17.2/fwup-1.17.2.tar.gz"
  sha256 "6363e2b613593c1c678c2de9d4b0e48014351059a602480c8119b6af02312fc6"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "46518e0ba2c51cc53c2a835ded4dad7c916411e86ed13c4d93126f72694710a7"
  end

  depends_on "pkgconf" => :build
  depends_on "confuse"
  depends_on "libarchive"

  deny_network_access!

  def install
    if OS.ohos?
      # OHOS clang 15 doesn't predefine the Arm crypto feature macros, and the
      # amalgamated mbedtls source includes arm_neon.h before defining them.
      # Use the bundled portable software AES implementation instead.
      ENV.append "CPPFLAGS", "-DMBEDTLS_NO_AES_HARDWARE"
    end

    system "./configure", *std_configure_args
    system "make", "install"
  end

  test do
    system bin/"fwup", "-g"
    assert_path_exists testpath/"fwup-key.priv", "Failed to create fwup-key.priv!"
    assert_path_exists testpath/"fwup-key.pub", "Failed to create fwup-key.pub!"
  end
end
