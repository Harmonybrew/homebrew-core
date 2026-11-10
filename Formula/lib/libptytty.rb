class Libptytty < Formula
  desc "Library for OS-independent pseudo-TTY management"
  homepage "https://software.schmorp.de/pkg/libptytty.html"
  url "https://dist.schmorp.de/libptytty/libptytty-2.0.tar.gz"
  sha256 "8033ed3aadf28759660d4f11f2d7b030acf2a6890cb0f7926fb0cfa6739d31f7"
  license "GPL-2.0-or-later"
  revision 1
  compatibility_version 1

  livecheck do
    url "https://dist.schmorp.de/libptytty/"
    regex(/href=.*?libptytty[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a0d7a75ad5345cc0f5d194d70771ab4367d3630092c60bde2146068295676f21"
  end

  depends_on "cmake" => :build
  # muslext supplies the utmpx accessors, which musl libc does not export.
  depends_on "muslext" if OS.ohos?

  deny_network_access!

  def install
    if OS.ohos?
      ENV.append "CFLAGS", "-include muslext/muslext.h"
      ENV.append "CXXFLAGS", "-include muslext/muslext.h"
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      ENV.append "LIBS", "-lmuslext"
    end
    system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include <libptytty.h>

      int main(void) {
        ptytty_init();
        PTYTTY p = ptytty_create();
        if (!p || !ptytty_get(p)) return 1;
        printf("ok\\n");
        ptytty_delete(p);
        return 0;
      }
    C

    system ENV.cc, "test.c", "-I#{include}", "-L#{lib}", "-lptytty", "-o", "test"
    system "./test"
  end
end
