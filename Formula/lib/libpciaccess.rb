class Libpciaccess < Formula
  desc "Generic PCI access library"
  homepage "https://www.x.org/"
  url "https://www.x.org/pub/individual/lib/libpciaccess-0.19.1.tar.xz"
  sha256 "4fe577ca49bc019a6a7d2250ce17c1b9be50d8e3035959dd51f8c2cf900ebe49"
  license "MIT"
  compatibility_version 1

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b368e43d763baea225b19954c25809bcb43889049c25f2b5d9d41a41c7a516aa"
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "util-macros" => :build
  depends_on :linux
  depends_on "zlib-ng-compat"

  def install
    # Work around Meson's automatic removal of RPATHs by explicitly passing in LDFLAGS
    ENV.append "LDFLAGS", "-Wl,-rpath,#{formula_opt_lib("zlib-ng-compat")}"

    system "meson", "setup", "build", *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    (testpath/"test.c").write <<~C
      #include "pciaccess.h"
      int main(int argc, char* argv[]) {
        int pci_system_init(void);
        const struct pci_id_match *match;
        struct pci_device_iterator *iter;
        struct pci_device *dev;
        return 0;
      }
    C
    system ENV.cc, "test.c", "-I#{include}", "-L#{lib}", "-lpciaccess"
  end
end
