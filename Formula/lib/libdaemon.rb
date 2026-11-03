class Libdaemon < Formula
  desc "C library that eases writing UNIX daemons"
  homepage "https://0pointer.de/lennart/projects/libdaemon/"
  url "https://0pointer.de/lennart/projects/libdaemon/libdaemon-0.14.tar.gz"
  sha256 "fd23eb5f6f986dcc7e708307355ba3289abe03cc381fc47a80bca4a50aa6b834"
  license "LGPL-2.1-or-later"

  livecheck do
    url :homepage
    regex(/href=.*?libdaemon[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5daa9624988a318943fab4d675033515e7fcb7fd5cac1c67de1f10c5302ea4ef"
  end

  depends_on "pkgconf" => :test

  # Fix -flat_namespace being used on Big Sur and later.
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/1cf441a0/Patches/libtool/configure-pre-0.4.2.418-big_sur.diff"
    sha256 "83af02f2aa2b746bb7225872cab29a253264be49db0ecebb12f841562d9a2923"
  end

  deny_network_access!

  def install
    args = ["--disable-silent-rules"]
    # OHOS uses musl, which has no <sys/unistd.h>; the optional example program
    # includes that glibc-only header. The library itself does not need it.
    args << "--disable-examples" if OS.ohos?
    # Help old config scripts identify arm64 linux
    args << "--build=aarch64-unknown-linux-gnu" if OS.linux? && Hardware::CPU.arm? && Hardware::CPU.is_64_bit?

    system "./configure", *std_configure_args, *args
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include <libdaemon/daemon.h>

      int main(void) {
        printf("%s\\n", daemon_ident_from_argv0("/usr/sbin/testd"));
        return 0;
      }
    C

    pkgconf_flags = shell_output("pkgconf --cflags --libs libdaemon").chomp.split
    system ENV.cc, "test.c", "-o", "test", *pkgconf_flags
    assert_equal "testd", shell_output("./test").strip
  end
end
