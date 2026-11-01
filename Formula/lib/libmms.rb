class Libmms < Formula
  desc "Library for parsing mms:// and mmsh:// network streams"
  homepage "https://sourceforge.net/projects/libmms/"
  url "https://downloads.sourceforge.net/project/libmms/libmms/0.6.4/libmms-0.6.4.tar.gz"
  sha256 "3c05e05aebcbfcc044d9e8c2d4646cd8359be39a3f0ba8ce4e72a9094bee704f"
  license "LGPL-2.1-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f6323950e1cf1a851d803fe6b8e606075cede80463bc582660f31ba5347bc7fc"
  end

  depends_on "pkgconf" => [:build, :test]
  depends_on "glib"

  deny_network_access!

  def install
    ENV.append "LDFLAGS", "-liconv" if OS.mac?
    system "./configure", *std_configure_args
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include <libmms/mms.h>

      static int fake_connect(void *data, const char *host, int port) {
        printf("%s:%d\\n", host, port);
        return -1;
      }

      int main(void) {
        mms_io_t io = *mms_get_default_io_impl();
        io.connect = fake_connect;
        return mms_connect(&io, NULL, "mms://media.example.com/live.asf", 128000) == NULL ? 0 : 1;
      }
    C

    pkgconf_flags = shell_output("pkgconf --cflags --libs libmms").chomp.split
    system ENV.cc, "test.c", "-o", "test", *pkgconf_flags
    assert_equal "media.example.com:1755", shell_output("./test").strip
  end
end
