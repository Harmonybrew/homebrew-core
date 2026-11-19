class Libirecovery < Formula
  desc "Library and utility to talk to iBoot/iBSS via USB"
  homepage "https://www.libimobiledevice.org/"
  url "https://github.com/libimobiledevice/libirecovery/releases/download/1.4.0/libirecovery-1.4.0.tar.bz2"
  sha256 "ea358430fdcedc00ae7d5764b3d03737f7345c91364fb91271bc6ceeee5d9cac"
  license "LGPL-2.1-only"
  head "https://github.com/libimobiledevice/libirecovery.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b6bbca5120a3ed52b5a2b0e939487e8d1be724e9d2a197a137bf61bd426f1941"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build
  depends_on "pkgconf" => :build
  depends_on "libimobiledevice-glue"

  on_macos do
    depends_on "libplist"
  end

  on_linux do
    depends_on "libusb"
    depends_on "readline"
  end

  def install
    configure = build.head? ? "./autogen.sh" : "./configure"

    if OS.ohos?
      # OHOS has no udev userspace or activation groups, so skip installing udev rules.
      args = ["--without-udev"]
      # The OHOS libimobiledevice-glue bottle needs an obsolete libplist soname,
      # so link the static glue archive against the current libplist instead.
      glue_lib = formula_opt_lib("libimobiledevice-glue")
      ENV["limd_glue_LIBS"] = "#{glue_lib}/libimobiledevice-glue-1.0.a -lplist-2.0"
    else
      args = nil
      args = ["--with-udevrulesdir=#{lib}/udev/rules.d"] if OS.linux?
    end
    system configure, "--disable-silent-rules", *args, *std_configure_args
    system "make", "install"
  end

  test do
    assert_match "ERROR: Unable to connect to device", shell_output("#{bin}/irecovery -f nothing 2>&1", 255)
  end
end
