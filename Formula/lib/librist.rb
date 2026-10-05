class Librist < Formula
  desc "Reliable Internet Stream Transport (RIST)"
  homepage "https://code.videolan.org/rist/"
  url "https://code.videolan.org/rist/librist/-/archive/v0.2.17/librist-v0.2.17.tar.gz"
  sha256 "2eb2ef89fc746088194dc7591fdabb4d753061b06f7074709edc375bc4d04467"
  license "BSD-2-Clause"
  compatibility_version 1
  head "https://code.videolan.org/rist/librist.git", branch: "master"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "9a8495b12358c2c10f5fbe3f273e1d911c11282cf798104575171b7acee9a14d"
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "cjson"
  depends_on "gmp" unless OS.ohos?
  depends_on "gnutls" unless OS.ohos?
  depends_on "libmicrohttpd"
  depends_on "lz4"
  # Harmonybrew: OHOS builds keep mbedtls@3 to preserve the existing evaluated
  # dependencies/build behavior; upstream switched to gnutls/nettle.
  depends_on "mbedtls@3" if OS.ohos?
  depends_on "nettle" unless OS.ohos?

  def install
    ENV.append "LDFLAGS", "-Wl,-rpath,#{rpath}"

    if OS.ohos?
      # Harmonybrew: keep the original mbedtls/meson invocation unchanged so the
      # existing OHOS package and bottle are unaffected by the gnutls switch.
      system "meson", "setup", "--default-library", "both", "-Dfallback_builtin=false", *std_meson_args, "build", "."
      system "meson", "compile", "-C", "build"
    else
      # Use gnutls as it is already a dependency via libmicrohttpd.
      # Also aligns with Debian and Fedora.
      args = %w[
        --default-library=both
        -Dfallback_builtin=false
        -Duse_nettle=true
        -Duse_mbedtls=false
      ]

      system "meson", "setup", "build", *args, *std_meson_args
      system "meson", "compile", "-C", "build", "--verbose"
    end
    system "meson", "install", "-C", "build"
  end

  test do
    assert_match "Starting ristsender", shell_output("#{bin}/ristsender 2>&1", 1)
  end
end
