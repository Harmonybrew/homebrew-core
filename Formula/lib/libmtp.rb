class Libmtp < Formula
  desc "Implementation of Microsoft's Media Transfer Protocol (MTP)"
  homepage "https://libmtp.sourceforge.net/"
  url "https://downloads.sourceforge.net/project/libmtp/libmtp/1.1.23/libmtp-1.1.23.tar.gz"
  sha256 "74a2b6e8cb4a0304e95b995496ea3ac644c29371649b892b856e22f12a0bdeed"
  license "LGPL-2.1-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "14f90cd17c5c06f39abf594740751de61e6dcea0f655de05d5bd7ee98a6031da"
  end

  depends_on "pkgconf" => :build
  depends_on "libusb"

  if OS.ohos?
    # OHOS uses musl libc, which does not provide the legacy rindex() function.
    patch do
      file "Patches/libmtp/0001-ohos-use-strrchr-instead-of-rindex.patch"
    end
  end

  def install
    system "./configure", "--disable-mtpz",
                          "--disable-silent-rules",
                          "--with-udev=#{lib}/udev",
                          *std_configure_args
    system "make", "install"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/mtp-getfile")
  end
end
