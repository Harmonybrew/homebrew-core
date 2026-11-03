class Hamlib < Formula
  desc "Ham radio control libraries"
  homepage "http://www.hamlib.org/"
  url "https://github.com/Hamlib/Hamlib/releases/download/4.7.2/hamlib-4.7.2.tar.gz"
  sha256 "ae1fcf2dbc80ea0786ea8f047b09399c3f7737d1930442f61a031708ed33e88f"
  license "LGPL-2.1-or-later"
  head "https://github.com/hamlib/hamlib.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ea80f4d8c3dcb8f8eeec2ab9822e788116f7ba4e5a9366088ae4e7925ac30c48"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "pkgconf" => :build
  depends_on "libtool"
  depends_on "libusb"
  depends_on "libusb-compat"

  on_linux do
    depends_on "readline"
  end

  if OS.ohos?
    # OHOS uses a musl-based libc whose headers do not provide mode_t
    # through hamlib/rig.h, breaking the Harris PRC-138 backend.
    patch do
      file "Patches/hamlib/0001-ohos-harris-mode-t.patch"
    end

    # OHOS's libc does not export pthread_cancel(), which libhamlib calls
    # when shutting down its async and Morse data handlers.
    patch do
      file "Patches/hamlib/0002-ohos-no-pthread-cancel.patch"
    end
  end

  deny_network_access!

  def install
    system "./bootstrap" if build.head?
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  test do
    system bin/"rigctl", "-V"
  end
end
