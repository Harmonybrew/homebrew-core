class Libpathrs < Formula
  desc "C-friendly API to make path resolution safer on Linux"
  homepage "https://github.com/cyphar/libpathrs"
  url "https://github.com/cyphar/libpathrs/archive/refs/tags/v0.2.7.tar.gz"
  sha256 "c5afd804bb347f9ba7489601c12191f24b485c94182086350419baec4ee257e3"
  license any_of: ["MPL-2.0", "LGPL-3.0-or-later"]
  head "https://github.com/cyphar/libpathrs.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b4a887936fc6ab9b90bbf4f9c14e653b8cf66d666dd53fe37f09183c5af8823b"
  end

  depends_on "lld" => :build
  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on :linux

  if OS.ohos?
    # install.sh needs GNU getopt, which is not part of the OHOS base system.
    depends_on "util-linux" => :build

    # OHOS uses a musl-like libc that does not define O_FSYNC.
    patch do
      file "Patches/libpathrs/0001-ohos-fsync.patch"
    end
  end

  def install
    # Not parallelizable because hack/with-crate-type.sh modifies Cargo.toml in-place
    ENV.deparallelize
    system "make", "release"
    # install.sh is the recommended installation method
    # https://github.com/cyphar/libpathrs/blob/main/INSTALL.md#installing
    system "./install.sh", "--prefix=#{prefix}", "--libdir=#{lib}"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <pathrs.h>
      #include <stdio.h>
      #include <unistd.h>

      int main(void) {
        int fd = pathrs_open_root("/tmp");
        if (fd < 0) return 1;
        int resolved = pathrs_inroot_resolve(fd, ".");
        close(fd);
        if (resolved < 0) return 1;
        close(resolved);
        return 0;
      }
    C
    system ENV.cc, "test.c", "-I#{include}", "-L#{lib}", "-lpathrs", "-o", "test"
    system "./test"
  end
end
