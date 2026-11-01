class Confuse < Formula
  desc "Configuration file parser library written in C"
  homepage "https://www.nongnu.org/confuse/manual/"
  url "https://github.com/libconfuse/libconfuse/releases/download/v3.4/confuse-3.4.tar.xz"
  sha256 "36bfa3928f9c323914c7c8317e8722cb22f41db69d7c9d4c24b4689fa955445d"
  license "ISC"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6a929479d96b6cf02d247ab7c0d693a17295850d6e2565c68776fc7be49e6190"
  end

  depends_on "pkgconf" => :build

  # OHOS' musl libc does not implement tmpfile() and fmemopen() reliably:
  # tmpfile() uses a hard-coded /data/local/tmp path, and fmemopen() only
  # updates the caller's buffer when the stream is explicitly flushed.
  # Keep the upstream tests intact by using a TMPDIR-aware temporary file
  # and flushing before closing it.
  if OS.ohos?
    patch do
      file "Patches/confuse/0001-ohos-test-tmpfile-and-fmemopen.patch"
    end
  end

  deny_network_access!

  def install
    system "./configure", *std_configure_args
    system "make", "check"
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <confuse.h>
      #include <stdio.h>

      cfg_opt_t opts[] =
      {
        CFG_STR("hello", NULL, CFGF_NONE),
        CFG_END()
      };

      int main(void)
      {
        cfg_t *cfg = cfg_init(opts, CFGF_NONE);
        if (cfg_parse_buf(cfg, "hello=world") == CFG_SUCCESS)
          printf("%s\\n", cfg_getstr(cfg, "hello"));
        cfg_free(cfg);
        return 0;
      }
    C
    system ENV.cc, "test.c", "-L#{lib}", "-lconfuse", "-o", "test"
    assert_match "world", shell_output("./test")
  end
end
