class Libfuse < Formula
  desc "Reference implementation of the Linux FUSE interface"
  homepage "https://github.com/libfuse/libfuse"
  url "https://github.com/libfuse/libfuse/releases/download/fuse-3.18.3/fuse-3.18.3.tar.gz"
  sha256 "bcd19582c5e30f7fe45dd86a5540e998590aa01903afc7ebcbeea6c8ac5421ee"
  license all_of: [
    "LGPL-2.1-only", # include/, lib/
    "GPL-2.0-only",  # bin/, sbin/
  ]
  compatibility_version 1
  head "https://github.com/libfuse/libfuse.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d0918d27de04aafd8208880f16d1776ef0200a40716a291f9364572cbe3b7cf1"
  end

  # OpenHarmony's musl-based libc provides neither pthread_cancel() nor
  # pthread_setcancelstate().  The patch makes the multi-threaded loop and the
  # LRU prune thread shut down cooperatively instead of by asynchronous
  # cancellation, so libfuse links against OHOS's libc.
  if OS.ohos?
    patch do
      file "Patches/libfuse/0001-ohos-avoid-pthread-cancel.patch"
    end
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on :linux

  def install
    args = %W[
      --sysconfdir=#{etc}
      -Dinitscriptdir=#{etc}/init.d
      -Dudevrulesdir=#{etc}/udev/rules.d
      -Duseroot=false
    ]
    system "meson", "setup", "build", *args, *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
    (pkgshare/"doc").install "doc/kernel.txt"
  end

  test do
    (testpath/"fuse-test.c").write <<~C
      #define FUSE_USE_VERSION 31
      #include <fuse3/fuse.h>
      #include <stdio.h>
      int main() {
        printf("%d%d\\n", FUSE_MAJOR_VERSION, FUSE_MINOR_VERSION);
        printf("%d\\n", fuse_version());
        return 0;
      }
    C
    system ENV.cc, "fuse-test.c", "-L#{lib}", "-I#{include}", "-D_FILE_OFFSET_BITS=64", "-lfuse3", "-o", "fuse-test"
    system "./fuse-test"
  end
end
