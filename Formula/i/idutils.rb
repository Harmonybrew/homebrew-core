class Idutils < Formula
  desc "ID database and query tools"
  homepage "https://www.gnu.org/software/idutils/"
  url "https://ftpmirror.gnu.org/idutils/idutils-4.6.tar.xz"
  mirror "https://ftp.gnu.org/gnu/idutils/idutils-4.6.tar.xz"
  sha256 "8181f43a4fb62f6f0ccf3b84dbe9bec71ecabd6dfdcf49c6b5584521c888aac2"
  license "GPL-3.0-or-later"
  revision 1

  livecheck do
    url :stable
    regex(/href=.*?idutils[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d994b0d7abaff3c4ed8668ca6d6b05b094e4ffad8a2d1855aa53358c00aa375b"
  end

  conflicts_with "coreutils", because: "both install `gid` and `gid.1`"
  depends_on "ohos-sdk-native" => :test if OS.ohos?

  patch :p0 do
    on_macos do
      url "https://raw.githubusercontent.com/macports/macports-ports/b76d1e48dac/editors/nano/files/secure_snprintf.patch"
      sha256 "57f972940a10d448efbd3d5ba46e65979ae4eea93681a85e1d998060b356e0d2"
      type :unofficial
    end
  end

  # Fix build on Linux. Upstream issue:
  # https://savannah.gnu.org/bugs/?57429
  # Patch submitted here:
  # https://savannah.gnu.org/patch/index.php?10240
  patch :DATA

  # gnulib's fseterr.c has no __OHOS__ branch, and the glibc workaround added in
  # the install method would make it poke glibc's opaque FILE internals, so patch
  # in the OHOS implementation needed to build idutils on OpenHarmony.
  if OS.ohos?
    patch do
      file "Patches/idutils/0001-port-gnulib-to-ohos.patch"
    end
  end

  def install
    args = ["--disable-silent-rules", "--with-lispdir=#{elisp}"]
    if OS.linux?
      # Help old config scripts identify arm64 linux
      args << "--build=aarch64-unknown-linux-gnu" if Hardware::CPU.arm? && Hardware::CPU.is_64_bit?
      # Workaround to use outdated gnulib with glibc 2.28+ based on gnulib fix[^1].
      # Upstream updated to newer gnulib[^2] which should fix issue in next release.
      #
      # [^1]: https://github.com/coreutils/gnulib/commit/4af4a4a71827c0bc5e0ec67af23edef4f15cee8e
      # [^2]: https://git.savannah.gnu.org/cgit/idutils.git/commit/?id=6efa403e105381a468d8b2cb8c254c1c217d1b53
      ENV.append_to_cflags "-D_IO_ftrylockfile -D_IO_IN_BACKUP=0x100"
    end

    system "./configure", *args, *std_configure_args
    system "make", "install"
  end

  test do
    # The OHOS sandbox has no /usr/include, so build the ID database from the
    # headers the toolchain ships instead.
    if OS.ohos?
      system bin/"mkid", formula_opt_prefix("ohos-sdk-native")/"sysroot/usr/include"
    else
      system bin/"mkid", "#{MacOS.sdk_path if OS.mac?}/usr/include"
    end

    system bin/"lid", "FILE"
  end
end

__END__
diff --git a/lib/stdio.in.h b/lib/stdio.in.h
index 0481930..79720e0 100644
--- a/lib/stdio.in.h
+++ b/lib/stdio.in.h
@@ -715,7 +715,6 @@ _GL_CXXALIASWARN (gets);
 /* It is very rare that the developer ever has full control of stdin,
    so any use of gets warrants an unconditional warning.  Assume it is
    always declared, since it is required by C89.  */
-_GL_WARN_ON_USE (gets, "gets is a security hole - use fgets instead");
 #endif
