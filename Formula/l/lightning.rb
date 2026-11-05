class Lightning < Formula
  desc "Generates assembly language code at run-time"
  homepage "https://www.gnu.org/software/lightning/"
  url "https://ftpmirror.gnu.org/gnu/lightning/lightning-2.2.3.tar.gz"
  mirror "https://ftp.gnu.org/gnu/lightning/lightning-2.2.3.tar.gz"
  sha256 "c045c7a33a00affbfeb11066fa502c03992e474a62ba95977aad06dbc14c6829"
  license "GPL-3.0-or-later"
  revision 1

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "eda3f06bf0af25c4e89a6789ea7a362041dec20d50b9523a5cffb482a8fca335"
  end

  depends_on "binutils" => :build # for libopcodes.a

  # upstream patch for fixing `Correct wrong ifdef causing missing mprotect call if NDEBUG is not defined`
  # Using local patch file as repository url can 502-error and server's cgit version is included in patch
  # https://cgit.git.savannah.gnu.org/cgit/lightning.git/patch/?id=bfd695a94668861a9447b29d2666f8b9c5dcd5bf
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/387bb81ddd33238404a43182d6daf36de73247e9/Patches/lightning/bfd695a94668861a9447b29d2666f8b9c5dcd5bf.patch"
    sha256 "57db78acba8aaa30ecd1d5f8dd8da23b229a31c988c85a52dbf1d7fd997650d6"
    type :backport
  end

  def install
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  test do
    # from https://www.gnu.org/software/lightning/manual/lightning.html#incr
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include <lightning.h>
      static jit_state_t *_jit;
      typedef int (*pifi)(int);
      int main(int argc, char *argv[]) {
        jit_node_t  *in;
        pifi incr;
        init_jit(argv[0]);
        _jit = jit_new_state();
        jit_prolog();
        in = jit_arg();
        jit_getarg(JIT_R0, in);
        jit_addi(JIT_R0, JIT_R0, 1);
        jit_retr(JIT_R0);
        incr = jit_emit();
        jit_clear_state();
        printf("%d + 1 = %d\\n", 5, incr(5));
        jit_destroy_state();
        finish_jit();
        return 0;
      }
    C
    system ENV.cc, "test.c", "-L#{lib}", "-llightning", "-o", "test"
    system "./test"
  end
end
