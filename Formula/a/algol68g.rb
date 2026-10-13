class Algol68g < Formula
  desc "Algol 68 compiler-interpreter"
  homepage "https://algol68genie.nl/en/algol-68-genie/"
  url "https://algol68genie.nl/algol68g-3.13.4.tar.gz"
  mirror "https://src.fedoraproject.org/repo/pkgs/algol68g/algol68g-3.13.4.tar.gz/sha512/3280e61a4bb594c167a94b03960eb048486a425422445187ca58e66989fa45ae6c49f8584a332091d8b28f1f5e3d02fcf94654caf1a035033ff59af2e4442f98/algol68g-3.13.4.tar.gz"
  sha256 "2fc732e6f11e63f492371f6414ae0cb2205370eb4250fb9d42b74be51b81a031"
  license "GPL-3.0-or-later"

  livecheck do
    url :homepage
    regex(/href=.*?algol68g[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0c60ca250185e0004ef866264a3d72f47bacf680a465b5aa61f79c0afbdafb3b"
  end

  depends_on "readline"

  uses_from_macos "curl"
  uses_from_macos "ncurses"

  on_linux do
    depends_on "libpq"
  end

  deny_network_access!

  def install
    system "./configure", *std_configure_args
    system "make", "install"
  end

  test do
    path = testpath/"hello.alg"
    path.write <<~ALGOL
      print("Hello World")
    ALGOL

    assert_equal "Hello World", shell_output("#{bin}/a68g #{path}").strip
  end
end
