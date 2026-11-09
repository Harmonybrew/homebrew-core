class Fakeroot < Formula
  desc "Provide a fake root environment"
  homepage "https://tracker.debian.org/pkg/fakeroot"
  url "https://ftp.debian.org/debian/pool/main/f/fakeroot/fakeroot_2.1.4.orig.tar.xz"
  sha256 "0822bd5a9f0cf19d2ba0546b88b0432d4d3d9917db62c57b74044ccadba06e49"
  license "GPL-3.0-or-later"
  revision 1

  livecheck do
    url "https://deb.debian.org/debian/pool/main/f/fakeroot/"
    regex(/href=.*?fakeroot[._-]v?(\d+(?:\.\d+)+)[._-]orig\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "269c598b466fe5272ce3ac5251411a91ac0b5ea70acaf494534962d0e6635562"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build

  on_linux do
    depends_on "libcap" => :build
    # util-linux is an OHOS-specific runtime dependency added by Harmonybrew
    # (no upstream fakeroot version declares it); keep it only on OHOS.
    depends_on "util-linux" if OS.ohos?
  end

  def install
    system "autoreconf", "--force", "--install", "--verbose"

    args = ["--disable-silent-rules"]
    args << "--disable-static" if OS.mac?
    # OHOS does not implement System V IPC (msgget/semget/etc.),
    # causing faked to crash with SIGSYS. Use TCP IPC instead.
    args << "--with-ipc=tcp" if OS.ohos?

    system "./configure", *args, *std_configure_args.reject { |s| s["--disable-debug"] }
    system "make"
    system "make", "install"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/fakeroot -v")
  end
end
