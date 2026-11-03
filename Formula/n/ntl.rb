class Ntl < Formula
  desc "C++ number theory library"
  homepage "https://libntl.org"
  url "https://libntl.org/ntl-11.6.0.tar.gz"
  sha256 "bc0ef9aceb075a6a0673ac8d8f47d5f8458c72fe806e4468fbd5d3daff056182"
  license "LGPL-2.1-or-later"

  livecheck do
    url "https://libntl.org/download.html"
    regex(/href=.*?ntl[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "482f964d33bc043c7e3d38421377c5736f88fecddac9c52fefa8459959115d80"
  end

  depends_on "gmp"

  def install
    args = ["PREFIX=#{prefix}", "SHARED=on"]

    if OS.ohos?
      # NTL's bundled libtool links shared libraries with -nostdlib, so clang
      # does not pull in compiler-rt automatically. Add the compiler-rt
      # builtins providing 128-bit integer division routines (__udivti3) to
      # the shared-library link only, leaving the static archive unchanged.
      builtins = Utils.safe_popen_read(ENV.cxx, "-print-file-name=libclang_rt.builtins.a").strip
      args << "LIBTOOL_LINK_LIBS=-lpthread -Wl,#{builtins}"
    end

    cd "src" do
      system "./configure", *args
      system "make"
      system "make", "install"
    end
  end

  test do
    (testpath/"square.cc").write <<~CPP
      #include <iostream>
      #include <NTL/ZZ.h>

      int main()
      {
          NTL::ZZ a;
          std::cin >> a;
          std::cout << NTL::power(a, 2);
          return 0;
      }
    CPP
    gmp = Formula["gmp"]
    flags = %W[
      -std=c++11
      -I#{include}
      -L#{gmp.opt_lib}
      -L#{lib}
      -lntl
      -lgmp
      -lpthread
    ]
    system ENV.cxx, "square.cc", "-o", "square", *flags
    assert_equal "4611686018427387904", pipe_output("./square", "2147483648")
  end
end
