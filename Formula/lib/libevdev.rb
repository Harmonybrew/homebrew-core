class Libevdev < Formula
  desc "Wrapper library for evdev devices"
  homepage "https://www.freedesktop.org/wiki/Software/libevdev/"
  url "https://www.freedesktop.org/software/libevdev/libevdev-1.14.0.tar.xz"
  sha256 "5a0966c7110648665983848bad696c7acba614a2160d2865d535397101007332"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d5cc603b28b44acb8150fff969d65944fea15d69374b17534aa3f9e71d544599"
  end

  depends_on "pkgconf" => :build
  depends_on "python@3.15" => :build
  depends_on :linux

  deny_network_access!

  def install
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <string.h>
      #include <stddef.h>
      #include <stdio.h>
      #include <libevdev/libevdev.h>

      int main(void) {
        int result = libevdev_new_from_fd(0, NULL);
        printf("%s\\n", strerror(-result));
      }
    C
    system ENV.cc, testpath/"test.c", "-I#{include}/libevdev-1.0", "-L#{lib}", "-levdev", "-o", "test"
    if OS.ohos?
      # OHOS uses musl, whose strerror(ENOTTY) is "Not a tty"; the upstream
      # expectation only matches the glibc/sandboxed Linux behavior.
      assert_equal "Not a tty", shell_output(testpath/"test").chomp
    else
      assert_equal "Permission denied", shell_output(testpath/"test").chomp
    end
  end
end
