class Fairymax < Formula
  desc "AI for playing Chess variants"
  homepage "https://www.chessvariants.com/index/msdisplay.php?itemid=MSfairy-max"
  url "https://deb.debian.org/debian/pool/main/f/fairymax/fairymax_5.0b.orig.tar.gz"
  sha256 "3e36ba168aa10179225f8dd6953d1c39c4cd4526572765b2e9c77717efe3e52f"
  license :public_domain

  livecheck do
    skip "No longer developed or maintained"
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "47dcd2ddfcd06e0578f6fe0ff962cf4fa963d09ebccbae9211d0fe36c6ddc8f3"
  end

  def install
    # Workaround for newer Clang
    ENV.append_to_cflags "-Wno-implicit-int" if DevelopmentTools.clang_build_version >= 1403

    system "make", "install", "prefix=#{prefix}", "CC=#{ENV.cc}"
  end

  test do
    output = pipe_output(bin/"fairymax", "hint\nquit\n", 0)
    refute_match(/piece-description file .* not found/, output)
  end
end
