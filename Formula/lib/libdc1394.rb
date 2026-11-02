class Libdc1394 < Formula
  desc "Provides API for IEEE 1394 cameras"
  homepage "https://damien.douxchamps.net/ieee1394/libdc1394/"
  url "https://downloads.sourceforge.net/project/libdc1394/libdc1394-2/2.2.7/libdc1394-2.2.7.tar.gz"
  sha256 "537ceb78dd3cef271a183f4a176191d1cecf85f025520e6bd3758b0e19e6609f"
  license "LGPL-2.1-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a0ff905e1495bd7ad9132900ed75c03ec1afec57f0e80e8f7b100e3593448e89"
  end

  on_linux do
    depends_on "pkgconf" => :build
    depends_on "libusb"
  end

  # fix issue due to bug in OSX Firewire stack
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/refs/heads/main/Patches/libdc1394/capture.patch"
    sha256 "6e3675b7fb1711c5d7634a76d723ff25e2f7ae73cd1fbf3c4e49ba8e5dcf6c39"
  end

  # Fix -flat_namespace being used on Big Sur and later.
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/refs/heads/main/Patches/libtool/configure-pre-0.4.2.418-big_sur.diff"
    sha256 "83af02f2aa2b746bb7225872cab29a253264be49db0ecebb12f841562d9a2923"
  end

  if OS.ohos?
    # OHOS has no FireWire kernel interface, so build only the libusb backend
    # instead of the Linux juju backend.
    patch do
      file "Patches/libdc1394/0001-ohos-disable-linux-firewire-backend.patch"
    end
  end

  def install
    system "./configure", "--disable-examples",
                          "--disable-sdltest",
                          *std_configure_args
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <dc1394/dc1394.h>

      int main(void) {
        dc1394error_t err;
        dc1394_t * d;
        dc1394camera_list_t * list;

        d = dc1394_new();
        if(!d)
          return 1;

        err = dc1394_camera_enumerate(d, &list);
        DC1394_ERR_RTN(err, "Failed to enumerate cameras");

        dc1394_camera_free_list(list);
        dc1394_free(d);
        return 0;
      }
    C

    system ENV.cc, "test.c", "-o", "test", "-L#{lib}", "-ldc1394"
    system "./test"
  end
end
