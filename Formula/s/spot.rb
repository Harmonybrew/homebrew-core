class Spot < Formula
  desc "Platform for LTL and ω-automata manipulation"
  homepage "https://spot.lre.epita.fr"
  url "https://www.lrde.epita.fr/dload/spot/spot-2.17.1.tar.gz"
  sha256 "d85c5938070beae1d66bea096e6299e30a8230a53bfed0dcca36b3c479f17751"
  license "GPL-3.0-or-later"

  livecheck do
    url "https://www.lrde.epita.fr/dload/spot/"
    regex(/href=.*?spot[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b599de2c1f339d52519ba55318afefbebbda23339cf9a21c4b8e9ba7363cb58c"
  end

  depends_on "python@3.14" => :build

  if OS.ohos?
    # OHOS's Clang 15 does not support parenthesized aggregate initialization
    # for var_owner in synthesis.cc; brace initialization is equivalent.
    patch do
      file "Patches/spot/0001-ohos-clang-parenthesized-aggregate-init.patch"
    end
  end

  def install
    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  test do
    randltl_output = pipe_output("#{bin}/randltl -n20 a b c d", "")
    assert_match "Xb R ((Gb R c) W d)", randltl_output

    ltlcross_output = pipe_output("#{bin}/ltlcross '#{bin}/ltl2tgba -H -D %f >%O' " \
                                  "'#{bin}/ltl2tgba -s %f >%O' '#{bin}/ltl2tgba -DP %f >%O' 2>&1", randltl_output)
    assert_match "No problem detected", ltlcross_output
  end
end
