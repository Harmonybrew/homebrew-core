class Sngrep < Formula
  desc "Command-line tool for displaying SIP calls message flows"
  homepage "https://github.com/irontec/sngrep"
  url "https://github.com/irontec/sngrep/releases/download/v1.10.1/sngrep-1.10.1.tar.gz"
  sha256 "ea7c0d19a9a9bc43f475483680142cd63696cc387130a3edbe47e725c112487f"
  license "GPL-3.0-or-later" => { with: "cryptsetup-OpenSSL-exception" }

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e1ee9d171169bfa5781722e75905c23e2792d696cc3223e6a9c4d567d37edbb8"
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
