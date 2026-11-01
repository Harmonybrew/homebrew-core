class Valgrind < Formula
  desc "Dynamic analysis tools (memory, debug, profiling)"
  homepage "https://www.valgrind.org/"
  url "https://sourceware.org/pub/valgrind/valgrind-3.28.0.tar.bz2"
  sha256 "9f7a18d128f05d3a80fea53e6953f34aad7200a425ceaee46099a8a798a7dd9c"
  license "GPL-2.0-or-later"

  livecheck do
    url "https://sourceware.org/pub/valgrind/"
    regex(/href=.*?valgrind[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6c143e2e3d4d5c786c4e7a4c557f5344ab75b3597d812810d6a76c56c1d0b506"
  end

  head do
    url "https://sourceware.org/git/valgrind.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build
  end

  depends_on :linux

  if OS.ohos?
    # Valgrind's configure only recognizes musl from a compiler triple that
    # contains "musl"; the OpenHarmony triple contains "ohos" instead.  vgdb
    # also calls pthread_cancel(), which OHOS' libc does not provide.
    patch do
      file "Patches/valgrind/0001-ohos-libc-detection-and-vgdb.patch"
    end
  end

  def install
    args = %W[
      --disable-dependency-tracking
      --prefix=#{prefix}
      --enable-only64bit
      --without-mpicc
    ]

    system "./autogen.sh" if build.head?

    system "./configure", *args
    if OS.ohos?
      # Valgrind's tool executables are static and are loaded at a fixed
      # address.  Superenv's --dynamic-linker injection would add a PT_INTERP
      # segment to them, which makes them crash when Valgrind execs them.
      # clang already selects the OHOS loader by default, so drop the flag.
      ENV["HOMEBREW_DYNAMIC_LINKER"] = nil

      # OHOS uses clang's compiler-rt and has no libgcc, while Valgrind's
      # tool link lines hard-code -lgcc.  Link the builtins from compiler-rt.
      make_args = ["TOOL_LDADD_COMMON=-lclang_rt.builtins"]
      system "make", *make_args
      system "make", "install", *make_args
    else
      system "make"
      system "make", "install"
    end
  end

  test do
    assert_match "usage", shell_output("#{bin}/valgrind --help")
  end
end
