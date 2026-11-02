class IsaL < Formula
  desc "Intelligent Storage Acceleration Library"
  homepage "https://github.com/intel/isa-l"
  url "https://github.com/intel/isa-l/archive/refs/tags/v2.32.1.tar.gz"
  sha256 "d9f7179ab0e14a3db9b610fac22793854a1435e8423ec9ce07f4cbedc5f92f5e"
  license "BSD-3-Clause"

  livecheck do
    url :stable
    regex(/^v?(\d+(:?\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7251f63d30fa15983acb8117b5e7b0993ef7fc5bac03e99de22bd89beb7d92e9"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build

  if OS.ohos?
    # OHOS clang 15 needs __ARM_FEATURE_SVE while parsing arm_sve.h and spells
    # SVE target features without a leading "+"; adjust the SVE source file.
    patch do
      file "Patches/isa-l/0001-ohos-clang15-sve-intrinsics.patch"
    end
  end

  on_intel do
    depends_on "nasm" => :build
  end

  def install
    system "./autogen.sh"
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make"
    system "make", "install"
    pkgshare.install "examples"
  end

  test do
    cp pkgshare/"examples/ec/ec_simple_example.c", testpath
    inreplace "ec_simple_example.c", "erasure_code.h", "isa-l.h"
    system ENV.cc, "ec_simple_example.c", "-L#{lib}", "-lisal", "-o", "test"
    assert_match "Pass", shell_output("./test")
  end
end
