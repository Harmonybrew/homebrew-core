class Tcsh < Formula
  desc "Enhanced, fully compatible version of the Berkeley C shell"
  homepage "https://www.tcsh.org/"
  url "https://astron.com/pub/tcsh/tcsh-6.24.16.tar.gz"
  mirror "https://ftp.osuosl.org/pub/blfs/conglomeration/tcsh/tcsh-6.24.16.tar.gz"
  sha256 "4208cf4630fb64d91d81987f854f9570a5a0e8a001a92827def37d0ed8f37364"
  license "BSD-3-Clause"

  livecheck do
    url "https://astron.com/pub/tcsh/"
    regex(/href=.*?tcsh[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f43512a1ae2e607a6c4e608629eb94ba48dcc030092f0de5c270a86c0355ae44"
  end

  uses_from_macos "libxcrypt"
  uses_from_macos "ncurses"

  # OHOS uses musl, which provides <shadow.h> but not getspnam().
  # Fall back to the regular passwd entry on OHOS.
  if OS.ohos?
    patch do
      file "Patches/tcsh/0001-ohos-avoid-missing-getspnam.patch"
    end
  end

  deny_network_access!

  def install
    system "./configure", "--prefix=#{prefix}", "--sysconfdir=#{etc}"
    system "make", "install"
    bin.install_symlink "tcsh" => "csh"
  end

  test do
    (testpath/"test.csh").write <<~CSH
      #!#{bin}/tcsh -f
      set ARRAY=( "t" "e" "s" "t" )
      foreach i ( `seq $#ARRAY` )
        echo -n $ARRAY[$i]
      end
    CSH
    assert_equal "test", shell_output("#{bin}/tcsh ./test.csh")
  end
end
