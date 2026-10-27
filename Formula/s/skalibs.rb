class Skalibs < Formula
  desc "Skarnet's library collection"
  homepage "https://skarnet.org/software/skalibs/"
  url "https://skarnet.org/software/skalibs/skalibs-2.16.0.0.tar.gz"
  sha256 "90a3deda94a40d7d6a4495fe6feaf91c0185e0428d59cbd150a1a468741269aa"
  license "ISC"
  head "git://git.skarnet.org/skalibs.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d0e31bd7465d1238131e5bb8ef4f4d7e29517fbdfd2414e95e7402aaff7a70e1"
  end

  def install
    if OS.ohos?
      # OHOS libc has no pthread_cancel(3); detach the worker if setup fails.
      inreplace "src/libplaynice/pthread_create_flat.c",
                "if (e) pthread_cancel(tth) ;",
                "if (e) pthread_detach(tth) ;"
    end

    args = %w[
      --disable-silent-rules
      --enable-shared
      --enable-pkgconfig
    ]
    system "./configure", *args, *std_configure_args
    system "make", "install"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <skalibs/skalibs.h>
      int main() {
        return 0;
      }
    C
    system ENV.cc, "test.c", "-L#{lib}", "-lskarnet", "-o", "test"
    system "./test"
  end
end
