class Libbladerf < Formula
  desc "USB 3.0 Superspeed Software Defined Radio Source"
  homepage "https://nuand.com/"
  url "https://github.com/Nuand/bladeRF.git",
      tag:      "2025.10",
      revision: "fcf9423325ae49f5fdd2e5b52ab68bfc2576ad47"
  license all_of: ["GPL-2.0-or-later", "LGPL-2.1-or-later", "MIT"]
  head "https://github.com/Nuand/bladeRF.git", branch: "master"

  # Upstream uses GitHub releases to indicate that a version is released
  # and they may retag a stable version before release, so the `GithubLatest`
  # strategy is necessary.
  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2f7a1ffe47eb83e66724fad6fa048349d01df6a4c1a7c7cbd4863a66a247f026"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "libusb"
  depends_on "ncurses"

  uses_from_macos "curl"
  uses_from_macos "libedit"

  if OS.ohos?
    # OHOS's musl-based libc has no pthread_cancel(), which libbladerf uses
    # only in timeout fallbacks before joining a worker thread.
    patch do
      file "Patches/libbladerf/0001-ohos-no-pthread-cancel.patch"
    end
  end

  def install
    ENV.prepend "CFLAGS", "-I#{MacOS.sdk_path}/usr/include/malloc" if OS.mac?
    args = %W[
      -DUDEV_RULES_PATH=#{lib}/udev/rules.d
    ]
    system "cmake", "-S", "host", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    system bin/"bladeRF-cli", "--version"
  end
end
