class Libptytty < Formula
  desc "Library for OS-independent pseudo-TTY management"
  homepage "https://software.schmorp.de/pkg/libptytty.html"
  url "https://dist.schmorp.de/libptytty/libptytty-2.0.tar.gz"
  sha256 "8033ed3aadf28759660d4f11f2d7b030acf2a6890cb0f7926fb0cfa6739d31f7"
  license "GPL-2.0-or-later"

  livecheck do
    url "https://dist.schmorp.de/libptytty/"
    regex(/href=.*?libptytty[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "85a97583a1b1ed657356faaaa183f08a84da91abc8aa2592e129ba9f5f1007a2"
  end

  depends_on "cmake" => :build

  deny_network_access!

  def install
    if OS.ohos?
      # OHOS musl exposes the utmpx struct but not getutxid/pututxline, so
      # disable the optional utmp/wtmp/lastlog session logging.
      system "cmake", "-S", ".", "-B", "build", "-DUTMP_SUPPORT=OFF", *std_cmake_args
    else
      system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    end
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
