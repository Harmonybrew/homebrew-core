class Libstrophe < Formula
  desc "XMPP library for C"
  homepage "https://strophe.im/libstrophe/"
  url "https://github.com/strophe/libstrophe/releases/download/0.14.0/libstrophe-0.14.0.tar.gz"
  sha256 "d079668474d5c3aa4555347c33e77014a1071629603557cc506a6bc6f82e01f5"
  license all_of: ["GPL-3.0-only", "MIT"]

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "30365c603145c5e7c7af06f3b76a81864b4dad9989c489ba67c6644333f0d9c6"
  end

  head do
    url "https://github.com/strophe/libstrophe.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build
  end

  depends_on "pkgconf" => :build
  depends_on "openssl@4"

  uses_from_macos "expat"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  def install
    system "./bootstrap.sh" if build.head?
    if OS.ohos?
      # OpenHarmony's libc headers do not declare getpass(3), so the optional
      # interactive examples fail to compile; the library itself is unaffected.
      system "./configure", "--disable-silent-rules", "--disable-examples", *std_configure_args
    else
      system "./configure", "--disable-silent-rules", *std_configure_args
    end
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <strophe.h>
      #include <assert.h>

      int main(void) {
        xmpp_ctx_t *ctx;
        xmpp_log_t *log;

        xmpp_initialize();
        log = xmpp_get_default_logger(XMPP_LEVEL_DEBUG);
        assert(log);

        ctx = xmpp_ctx_new(NULL, log);
        assert(ctx);

        xmpp_ctx_free(ctx);
        xmpp_shutdown();
        return 0;
      }
    C
    flags = ["-I#{include}/", "-L#{lib}", "-lstrophe"]
    system ENV.cc, "-o", "test", "test.c", *(flags + ENV.cflags.to_s.split)
    system "./test"
  end
end
