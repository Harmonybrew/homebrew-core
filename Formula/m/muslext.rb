class Muslext < Formula
  desc "Compatibility extension library for musl libc"
  homepage "https://github.com/hqzing/muslext"
  url "https://github.com/hqzing/muslext/archive/refs/tags/v1.5.0.tar.gz"
  sha256 "3b0184ec8c2f9db33121a10b69610a5ab71ae369c5c5bb6a0d2ccec689dfb6b1"
  license "0BSD"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a8c5302b5f3372d36cc14b2c1b4e401c67a7504ec69d440e8c0cb79f265ee4d7"
  end

  keg_only "its headers could shadow libc headers"

  depends_on :linux

  deny_network_access!

  def install
    system "make", "install", "PREFIX=#{prefix}"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <fts.h>
      #include <string.h>
      int main(void) {
        char *paths[] = { ".", NULL };
        FTS *fts = fts_open(paths, FTS_PHYSICAL, NULL);
        if (fts == NULL) return 1;
        FTSENT *entry;
        int saw_self = 0;
        while ((entry = fts_read(fts)) != NULL)
          if (strcmp(entry->fts_name, "test.c") == 0) saw_self = 1;
        fts_close(fts);
        return saw_self ? 0 : 1;
      }
    C
    system ENV.cc, "-I#{include}", "test.c", "-L#{lib}", "-lmuslext",
           "-Wl,-rpath,#{lib}", "-o", "test"
    system "./test"

    (testpath/"headers.c").write <<~C
      #include <muslext/dirent.h>
      #include <muslext/getpass.h>
      #include <muslext/pthread.h>
      #include <muslext/qsort_r.h>
      #include <muslext/shadow.h>
      #include <muslext/statx.h>
      #include <muslext/utmpx.h>
      int main(void) { return 0; }
    C
    system ENV.cc, "-I#{include}", "headers.c", "-L#{lib}", "-lmuslext",
           "-Wl,-rpath,#{lib}", "-o", "headers"
    system "./headers"

    (testpath/"affinity.c").write <<~C
      #include <muslext/pthread_affinity.h>
      int main(void) {
        cpu_set_t set;
        CPU_ZERO(&set);
        return 0;
      }
    C
    system ENV.cc, "-D_GNU_SOURCE", "-I#{include}", "affinity.c", "-L#{lib}", "-lmuslext",
           "-Wl,-rpath,#{lib}", "-o", "affinity"
    system "./affinity"
  end
end
