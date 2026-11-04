class LibnetfilterQueue < Formula
  desc "Userspace API to packets queued by the kernel packet filter"
  homepage "https://www.netfilter.org/projects/libnetfilter_queue"
  url "https://www.netfilter.org/projects/libnetfilter_queue/files/libnetfilter_queue-1.0.5.tar.bz2"
  sha256 "f9ff3c11305d6e03d81405957bdc11aea18e0d315c3e3f48da53a24ba251b9f5"
  license "LGPL-2.0-or-later"

  livecheck do
    url "https://www.netfilter.org/projects/libnetfilter_queue/downloads.html"
    regex(/href=.*?libnetfilter_queue[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8b56243e0cc96b563a28346a182e08fe9aecef0a7fbb90d9a7935b0d2b650e41"
  end

  depends_on "pkgconf" => :build
  depends_on "libmnl"
  depends_on "libnfnetlink"
  depends_on :linux

  if OS.ohos?
    # OHOS ships kernel UAPI nfnetlink headers that redefine the copies bundled
    # with libnfnetlink. Include the library header first so its guards win.
    patch do
      file "Patches/libnetfilter-queue/0001-ohos-nfnetlink-include-order.patch"
    end
  end

  def install
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  test do
    # OHOS: its nfnetlink UAPI headers clash with the copies bundled in
    # libnfnetlink, so include the library header first and skip the duplicate.
    (testpath/"test.c").write <<~C
      #include <errno.h>
      #include <stdio.h>
      #include <stdlib.h>
      #include <unistd.h>
      #include <string.h>
      #include <time.h>
      #include <arpa/inet.h>

      #include <libmnl/libmnl.h>
      #{"#include <libnetfilter_queue/libnetfilter_queue.h>" if OS.ohos?}
      #include <linux/netfilter.h>
      #{"#include <linux/netfilter/nfnetlink.h>" unless OS.ohos?}

      #include <linux/types.h>
      #include <linux/netfilter/nfnetlink_queue.h>

      #include <libnetfilter_queue/libnetfilter_queue.h>

      int main(int argc, char *argv[])
      {
        struct mnl_socket *nl;
        char buf[NFQA_CFG_F_MAX];
      }
    C

    if OS.ohos?
      # OHOS is musl-based and its sys/socket.h only hides sockaddr_storage when
      # __MUSL__ is defined; superenv sets it for the build, not for the test.
      system ENV.cc, "-D__MUSL__", "test.c", "-I#{include}", "-L#{lib}", "-lmnl", "-o", "test"
    else
      system ENV.cc, "test.c", "-I#{include}", "-L#{lib}", "-lmnl", "-o", "test"
    end
  end
end
