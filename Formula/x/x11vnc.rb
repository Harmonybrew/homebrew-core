class X11vnc < Formula
  desc "VNC server for real X displays"
  homepage "https://github.com/LibVNC/x11vnc"
  url "https://github.com/LibVNC/x11vnc/archive/refs/tags/0.9.17.tar.gz"
  sha256 "3ab47c042bc1c33f00c7e9273ab674665b85ab10592a8e0425589fe7f3eb1a69"
  license "GPL-2.0-or-later" => { with: "x11vnc-openssl-exception" }
  head "https://github.com/LibVNC/x11vnc.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e7b62cbdcff67dc3a49a57f527aa143c520e70ac7f6a6f79f721495c08e67de1"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "pkgconf" => :build
  depends_on "libvncserver"
  depends_on "openssl@4"

  uses_from_macos "libxcrypt"

  def install
    # Fix compile with newer Clang
    ENV.append_to_cflags "-Wno-implicit-function-declaration" if DevelopmentTools.clang_build_version >= 1403
    ENV.append_to_cflags "-Wno-int-conversion" if DevelopmentTools.clang_build_version >= 1500
    ENV.append "CFLAGS", "-std=gnu17" if DevelopmentTools.clang_build_version >= 1700

    if OS.ohos?
      # OHOS clang reports its upstream version (15.0.4), so the Apple-style
      # >= 1500 check above does not fire. Suppress the int-conversion errors
      # from the NO_X11 stubs (for example, a Bool function returning NULL).
      ENV.append_to_cflags "-Wno-int-conversion"

      # OHOS has a utmpx.h without getutxent/setutxent and its libc exports
      # neither, so disable the optional utmp-based login guessing feature.
      ENV["ac_cv_header_utmpx_h"] = "no"
    end

    system "./autogen.sh", "--disable-silent-rules",
                           "--mandir=#{man}",
                           "--without-x",
                           *std_configure_args
    system "make", "install"
  end

  test do
    system bin/"x11vnc", "--version"
  end
end
