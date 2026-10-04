class Direvent < Formula
  desc "Monitors events in the file system directories"
  homepage "https://www.gnu.org.ua/software/direvent/direvent.html"
  url "https://ftpmirror.gnu.org/direvent/direvent-5.5.tar.gz"
  mirror "https://ftp.gnu.org/gnu/direvent/direvent-5.5.tar.gz"
  sha256 "0e16c0b4b3e6f7673e9b4f31d81ab01236ad22f83538512f3b2f58f9f96fdcb7"
  license "GPL-3.0-or-later"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e27cb076ba37339cb51d256dc0f71078f32882ad37b462a8d75b782c03682f84"
  end

  # Fix macOS build: clock_nanosleep/TIMER_ABSTIME are unavailable.
  # Issue ref: https://puszcza.gnu.org.ua/bugs/index.php?678
  patch :DATA

  if OS.ohos?
    # OHOS: when brew runs without a TTY (e.g. in `brew test`) COLUMNS is 0.
    # parseopt then left the right margin at 0, so the wordwrap buffer was never
    # allocated and the first write dereferenced NULL.  Reject a zero/invalid
    # COLUMNS and fall back to the default margin.
    patch do
      file "Patches/direvent/0001-fix-wordwrap-columns-zero.patch"
    end
  end

  def install
    # Fix compile with newer Clang
    ENV.append_to_cflags "-Wno-implicit-function-declaration" if DevelopmentTools.clang_build_version >= 1403

    system "./configure", "--disable-dependency-tracking",
                          "--disable-silent-rules",
                          "--prefix=#{prefix}"
    system "make"
    system "make", "install"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/direvent --version")
  end
end

__END__
--- a/src/progman.c
+++ b/src/progman.c
@@ -244,6 +244,32 @@
 	}
 }

+/*
+ * Sleep until the absolute DEADLINE (CLOCK_MONOTONIC).  Returns non-zero if
+ * interrupted by a signal (so the caller loops again), zero once the deadline
+ * is reached.  clock_nanosleep with TIMER_ABSTIME is not available everywhere
+ * (e.g. macOS), so fall back to a relative nanosleep there.
+ */
+static int
+drain_wait(struct timespec *deadline)
+{
+#ifdef TIMER_ABSTIME
+	return clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, deadline, NULL);
+#else
+	struct timespec now, rel;
+	clock_gettime(CLOCK_MONOTONIC, &now);
+	rel.tv_sec = deadline->tv_sec - now.tv_sec;
+	rel.tv_nsec = deadline->tv_nsec - now.tv_nsec;
+	if (rel.tv_nsec < 0) {
+		rel.tv_nsec += NANOSEC;
+		--rel.tv_sec;
+	}
+	if (rel.tv_sec < 0)
+		return 0;
+	return nanosleep(&rel, NULL);
+#endif
+}
+
 void
 process_drain(void)
 {
@@ -263,8 +289,7 @@

 	do {
 		process_cleanup(1);
-	} while (proc_list &&
-		 clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &ts, NULL));
+	} while (proc_list && drain_wait(&ts));


 	if (proc_list) {
