class Libpng < Formula
  desc "Library for manipulating PNG images"
  homepage "https://www.libpng.org/pub/png/libpng.html"
  url "https://downloads.sourceforge.net/project/libpng/libpng16/1.6.58/libpng-1.6.58.tar.xz"
  mirror "https://sourceforge.mirrorservice.org/l/li/libpng/libpng16/1.6.58/libpng-1.6.58.tar.xz"
  sha256 "28eb403f51f0f7405249132cecfe82ea5c0ef97f1b32c5a65828814ae0d34775"
  license "libpng-2.0"
  revision 1
  compatibility_version 1

  livecheck do
    url :stable
    regex(%r{url=.*?/libpng[._-]v?(\d+(?:\.\d+)+)\.t}i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "88185ebb9db07212f83d275b91bb27eb28c158f1d638abd7fbdf95058ef6ee73"
  end

  head do
    url "https://github.com/pnggroup/libpng.git", branch: "libpng16"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build
  end

  on_linux do
    depends_on "zlib-ng-compat"

    # Upstream stages a regenerated test PNG because the tarball's pngtest.png
    # fails `make test` against zlib-ng-compat. Keep OHOS on its existing
    # (test-free) build, so only declare the resource off OHOS.
    unless OS.ohos?
      # Use Fedora's regenerated test PNG for zlib-ng-compat compression
      resource "pngtest.png" do
        url "https://src.fedoraproject.org/rpms/libpng/raw/49e9a06ca115aaa911dd3419ee79c1870d1428fb/f/pngtest.png"
        sha256 "f925a657a5343cfb724414c01e87afd4d60b1f82a46edc0e11f016a126f84064"
      end
    end
  end

  deny_network_access!

  def install
    # OHOS keeps the original build sequence: no staged test PNG and no `make test`.
    resource("pngtest.png").stage(buildpath) if OS.linux? && !OS.ohos?

    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make"
    system "make", "test" unless OS.ohos?
    system "make", "install"

    # Avoid rebuilds of dependants that hardcode this path.
    inreplace lib/"pkgconfig/libpng.pc", prefix, opt_prefix
  end

  test do
    (testpath/"test.c").write <<~C
      #include <png.h>

      int main(void)
      {
        png_structp png_ptr;
        png_ptr = png_create_write_struct(PNG_LIBPNG_VER_STRING, NULL, NULL, NULL);
        png_destroy_write_struct(&png_ptr, (png_infopp)NULL);
        return 0;
      }
    C
    system ENV.cc, "test.c", "-I#{include}", "-L#{lib}", "-lpng", "-o", "test"
    system "./test"
  end
end
