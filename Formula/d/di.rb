class Di < Formula
  desc "Advanced df-like disk information utility"
  homepage "https://diskinfo-di.sourceforge.io/"
  url "https://downloads.sourceforge.net/project/diskinfo-di/di-6.2.2.2.tar.gz"
  sha256 "19eeeb7ebcad3061ae7814cdae5593accfb2bb261ce24795a604a282cbfc60fe"
  license "Zlib"
  revision 1

  # This only matches tarballs in the root directory, as a way of avoiding
  # unstable versions in the `/beta` subdirectory.
  livecheck do
    url :stable
    regex(%r{url=.*?/files/di[._-]v?(\d+(?:\.\d+)+)\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7fc57987aa1fec2df3fc238b38cc9f4b7c8b7ad3dba10e9ecdb871f546d1a622"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build

  def install
    # OHOS does not have /etc/mtab; use /proc/mounts instead.
    if OS.ohos?
      inreplace "digetentries.c",
        '#    define DI_MOUNT_FILE       MOUNTED',
        '#    define DI_MOUNT_FILE        "/proc/mounts"'
    end

    args = %W[
      -DDI_BUILD=Release
      -DDI_VERSION=#{version}
      -DDI_LIBVERSION=#{version}
      -DDI_SOVERSION=#{version.major}
      -DDI_RELEASE_STATUS=production
    ]

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/di --version")
    system bin/"di"
  end
end
