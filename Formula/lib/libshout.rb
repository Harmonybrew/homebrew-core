class Libshout < Formula
  desc "Data and connectivity library for the Icecast server"
  homepage "https://icecast.org/"
  url "https://ftp.osuosl.org/pub/xiph/releases/libshout/libshout-2.4.6.tar.gz"
  mirror "https://mirror.csclub.uwaterloo.ca/xiph/releases/libshout/libshout-2.4.6.tar.gz"
  sha256 "39cbd4f0efdfddc9755d88217e47f8f2d7108fa767f9d58a2ba26a16d8f7c910"
  license "LGPL-2.0-or-later"
  compatibility_version 1

  livecheck do
    url "https://ftp.osuosl.org/pub/xiph/releases/libshout/?C=M&O=D"
    regex(%r{href=(?:["']?|.*?/)libshout[._-]v?(\d+(?:\.\d+)+)\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e00d0ccb4010dcc4f3d680832fc055ffb1e2c630234743a3db0a4b78876402bf"
  end

  depends_on "pkgconf" => [:build, :test]
  depends_on "libogg"
  depends_on "libvorbis"
  depends_on "openssl@4"
  depends_on "speex"
  depends_on "theora"

  # Fix -flat_namespace being used on Big Sur and later.
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/refs/heads/main/Patches/libtool/configure-big_sur.diff"
    sha256 "35acd6aebc19843f1a2b3a63e880baceb0f5278ab1ace661e57a502d9d78c93c"
  end

  if OS.ohos?
    # OHOS uses a musl-based libc without the POSIX thread cancellation API.
    # libshout never cancels threads, so skip enabling cancellation there.
    patch do
      file "Patches/libshout/0001-ohos-thread-cancel.patch"
    end
  end

  deny_network_access!

  def install
    # Fix compile with newer Clang
    ENV.append_to_cflags "-Wno-implicit-function-declaration" if DevelopmentTools.clang_build_version >= 1403

    system "./configure", *std_configure_args
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include <shout/shout.h>

      int main(void) {
        shout_init();
        shout_t *shout = shout_new();
        if (shout == NULL) return 1;
        if (shout_set_host(shout, "127.0.0.1") != SHOUTERR_SUCCESS) return 1;
        printf("%s %s\\n", shout_version(NULL, NULL, NULL), shout_get_host(shout));
        shout_free(shout);
        shout_shutdown();
        return 0;
      }
    C
    pkgconf_flags = shell_output("pkgconf --cflags --libs shout").chomp.split
    system ENV.cc, "test.c", "-o", "test", *pkgconf_flags
    assert_equal "#{version} 127.0.0.1", shell_output("./test").strip
  end
end
