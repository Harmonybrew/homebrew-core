class Xmake < Formula
  desc "Cross-platform build utility based on Lua"
  homepage "https://xmake.io/"
  url "https://github.com/xmake-io/xmake/releases/download/v3.1.2/xmake-v3.1.2.tar.gz"
  sha256 "0e068e76c66dddd87573a31b77f37c8c4ebe7d50b0fb48d507dcb902c77e6cc4"
  license "Apache-2.0"
  head "https://github.com/xmake-io/xmake.git", branch: "dev"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "98fee394daa182556a50e7a090a3de7e66f5c99262c5d6279c34cec4bd120c65"
  end

  uses_from_macos "ncurses"

  on_linux do
    depends_on "readline"
  end

  deny_network_access!

  if OS.ohos?
    # OpenHarmony's musl-based libc does not provide pthread_setaffinity_np,
    # so use tbox's built-in no-op fallback instead of the Linux implementation.
    patch do
      file "Patches/xmake/0001-ohos-disable-pthread-affinity.patch"
    end
  end

  def install
    system "./configure"
    system "make"
    system "make", "install", "PREFIX=#{prefix}"
  end

  test do
    ENV.delete "CPATH"
    # Homebrew on OpenHarmony runs as root, which xmake refuses by default.
    ENV["XMAKE_ROOT"] = "y" if OS.ohos?
    system bin/"xmake", "create", "test"
    cd "test" do
      system bin/"xmake"
      assert_equal "hello world!", shell_output("#{bin}/xmake run").chomp
    end
  end
end
