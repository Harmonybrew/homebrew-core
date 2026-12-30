class LibcapNg < Formula
  desc "Library for Linux that makes using posix capabilities easy"
  homepage "https://people.redhat.com/sgrubb/libcap-ng/"
  url "https://github.com/stevegrubb/libcap-ng/archive/refs/tags/v1.0.tar.gz"
  sha256 "c6d1d1bff16023846300bf73b6b06339a1c0753a9c0557500bc3d71e7764f865"
  license all_of: ["LGPL-2.1-or-later", "GPL-2.0-or-later"]
  revision 1
  head "https://github.com/stevegrubb/libcap-ng.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "fe9e25bc5ae249027d343b31235c5a043bbd089f8bcf4bdd8cc618bb67369471"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build
  depends_on "m4" => :build
  depends_on "ohos-sdk-native" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "python-setuptools" => :build
  depends_on "python@3.14" => [:build, :test]
  depends_on "swig" => :build
  depends_on :linux

  def install
    system "./autogen.sh"
    # OpenHarmony's sysroot does not provide <linux/capability.h> on the
    # compiler's default include search path, so point configure at the SDK's
    # copy explicitly.
    configure_args = []
    if OS.ohos?
      capability_header = formula_opt_prefix("ohos-sdk-native")/"sysroot/usr/include/linux/capability.h"
      configure_args << "--with-capability-header=#{capability_header}"
    end
    system "./configure", "--disable-silent-rules",
                          "--with-python3",
                          *configure_args,
                          *std_configure_args
    system "make", "install", "py3execdir=#{prefix/Language::Python.site_packages(python3)}"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include <cap-ng.h>

      int main(int argc, char *argv[])
      {
        if(capng_have_permitted_capabilities() > -1)
          printf("ok");
      }
    C
    system ENV.cc, "test.c", "-I#{include}", "-L#{lib}", "-lcap-ng", "-o", "test"
    assert_equal "ok", `./test`
    system python3, "-c", "import capng"
  end
end
