class Muslext < Formula
  desc "Compatibility extension library for musl libc"
  homepage "https://github.com/hqzing/muslext"
  url "https://github.com/hqzing/muslext/archive/refs/tags/v1.1.0.tar.gz"
  sha256 "1a0474c631d1f7cb0b90b423bde5840083e34220479ca44ae95ac55d0267e861"
  license "0BSD"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "198092f11638466ea27a7abc8f912b643005532cce0f0a61bcdf43c26ac865fe"
  end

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
      #include <muslext/getpass.h>
      #include <muslext/qsort_r.h>
      #include <muslext/shadow.h>
      #include <muslext/statx.h>
      #include <muslext/utmpx.h>
      int main(void) { return 0; }
    C
    system ENV.cc, "-I#{include}", "headers.c", "-L#{lib}", "-lmuslext",
           "-Wl,-rpath,#{lib}", "-o", "headers"
    system "./headers"
  end
end
