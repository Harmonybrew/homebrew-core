class Sngrep < Formula
  desc "Command-line tool for displaying SIP calls message flows"
  homepage "https://github.com/irontec/sngrep"
  url "https://github.com/irontec/sngrep/releases/download/v1.10.0/sngrep-1.10.0.tar.gz"
  sha256 "2a66d9b8b2a58f1a0486fe77760d23b30e3a98c7f2288a1fc8623826b6ebd5a2"
  license "GPL-3.0-or-later" => { with: "cryptsetup-OpenSSL-exception" }

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "bfdb202b97025267e9adf11158754b8673ea0a69f98c4d4e3311e3c849c45e13"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "pkgconf" => :build

  depends_on "ncurses"
  depends_on "openssl@4"

  uses_from_macos "libpcap"

  if OS.ohos?
    # OpenHarmony's musl-based libc does not provide pthread_cancel().
    # Wake the capture thread through libpcap instead of cancelling it.
    patch do
      file "Patches/sngrep/0001-ohos-no-pthread-cancel.patch"
    end
  end

  def install
    ENV.append_to_cflags "-I#{formula_opt_include("ncurses")}/ncursesw" if OS.linux?

    system "./bootstrap.sh"
    system "./configure", "--disable-silent-rules",
                          "--with-openssl",
                          *std_configure_args
    system "make", "install"
  end

  test do
    system bin/"sngrep", "-NI", test_fixtures("test.pcap")
  end
end
