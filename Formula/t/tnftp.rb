class Tnftp < Formula
  desc "NetBSD's FTP client"
  homepage "https://cdn.netbsd.org/pub/NetBSD/misc/tnftp/"
  url "https://cdn.netbsd.org/pub/NetBSD/misc/tnftp/tnftp-20260211.tar.gz"
  mirror "https://www.mirrorservice.org/sites/ftp.netbsd.org/pub/NetBSD/misc/tnftp/tnftp-20260211.tar.gz"
  sha256 "101cda6927e5de4338ad9d4b264304d7d15d6a78b435968a7b95093e0a2efe03"
  license all_of: [
    "BSD-2-Clause",
    "BSD-3-Clause", # src/domacro.c
    "ISC", # libnetbsd/{strlcat.c,strlcpy.c} (Linux)
  ]
  revision 1

  livecheck do
    url :homepage
    regex(/href=.*?tnftp[._-]v?(\d+(?:\.\d+)*)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "cf40006c37840f07f45430928e8050fb6cce196f20ca1b8f130eb9ece44287b7"
  end

  # OHOS: libc aborts when a descriptor is wrapped twice with fdopen(3).
  if OS.ohos?
    patch do
      file "Patches/tnftp/0002-ohos-avoid-double-fdopen.patch"
    end
  end

  # muslext supplies getpass(3), which musl libc does not export.
  depends_on "muslext" if OS.ohos?

  uses_from_macos "bison" => :build
  uses_from_macos "libedit"
  uses_from_macos "ncurses"

  conflicts_with "inetutils", because: "both install `ftp' binaries"

  allow_network_access! :test

  def install
    if OS.ohos?
      ENV.append "CFLAGS", "-include muslext/getpass.h"
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      ENV.append "LIBS", "-lmuslext"
    end

    # Remove bundled libedit. Still need Makefile.in to configure
    rm_r(Dir["libedit/*"] - ["libedit/Makefile.in"])

    system "./configure", "--without-local-libedit", *std_configure_args
    system "make", "install"

    # Add compatibility symlinks as we used to manually install as `ftp`
    bin.install_symlink "tnftp" => "ftp"
    man1.install_symlink "tnftp.1" => "ftp.1"
  end

  test do
    system bin/"tnftp", "ftp://ftp.netbsd.org/pub/NetBSD/README"
    assert_match "This directory contains files related to NetBSD", File.read("README")
  end
end
