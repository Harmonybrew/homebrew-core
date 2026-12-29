class Snapraid < Formula
  desc "Backup program for disk arrays"
  homepage "https://www.snapraid.it/"
  url "https://github.com/amadvance/snapraid/releases/download/v15.3/snapraid-15.3.tar.gz"
  sha256 "2844cbfa7838dc9546ce7349820b56b4b17581d38844e899e4799a0f3abb4431"
  license "GPL-3.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b72e95dbcd8fb89c22e31901b79e7d57ccb59dbac8fb929cdb66f85ba4fa2961"
  end

  head do
    url "https://github.com/amadvance/snapraid.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
  end

  # OHOS: the SDK's Clang 15 does not recognize the AArch64 "nofp" target
  # attribute used by snapraid 15.3 for its NEON kernels. Clang 15 accepts
  # "general-regs-only" on AArch64 with the same register-restriction effect.
  if OS.ohos?
    patch do
      file "Patches/snapraid/0001-ohos-clang15-neon-target.patch"
    end
  end

  deny_network_access!

  def install
    system "./autogen.sh" if build.head?
    system "./configure", "--prefix=#{prefix}"
    system "make", "install"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/snapraid --version")
  end
end
