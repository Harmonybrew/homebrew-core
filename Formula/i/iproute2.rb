class Iproute2 < Formula
  desc "Linux routing utilities"
  homepage "https://wiki.linuxfoundation.org/networking/iproute2"
  url "https://mirrors.edge.kernel.org/pub/linux/utils/net/iproute2/iproute2-7.4.0.tar.xz"
  sha256 "4aeec92e1997e8a01ed67dd3677f243dd8c4342f972e82e7cd57dfdad92ec250"
  license "GPL-2.0-only"
  head "https://git.kernel.org/pub/scm/network/iproute2/iproute2.git", branch: "main"

  livecheck do
    url "https://mirrors.edge.kernel.org/pub/linux/utils/net/iproute2/"
    regex(/href=.*?iproute2[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4904b583ed2b0cd0d53e29e5b0d965c2c8b1fb75b9bf639d881594c07020e1d6"
  end

  depends_on "bison" => :build
  depends_on "flex" => :build
  depends_on "ohos-sdk-native" => :build if OS.ohos?
  depends_on "pkgconf" => :build

  depends_on "elfutils"
  depends_on "libbpf"
  depends_on "libcap"
  depends_on "libmnl"
  depends_on "libtirpc"
  depends_on :linux
  depends_on "muslext" if OS.ohos?

  deny_network_access!

  if OS.ohos?
    # OpenHarmony is musl-based and its libc/UAPI headers differ from glibc.
    # These patches add small portability fallbacks only for OHOS builds.
    patch do
      file "Patches/iproute2/0001-ohos-sockaddr-storage.patch"
    end
    patch do
      file "Patches/iproute2/0003-ohos-rindex.patch"
    end
    patch do
      file "Patches/iproute2/0004-ohos-libtirpc-rpcent.patch"
    end
    patch do
      file "Patches/iproute2/0005-ohos-flex-nounput.patch"
    end
  end

  def install
    if OS.ohos?
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      inreplace "ip/ipseg6.c", "#include <linux/if.h>",
                "#include <linux/if.h>\n#include <muslext/getpass.h>"
    end

    if OS.ohos?
      system "make", "KERNEL_INCLUDE=#{formula_opt_prefix("ohos-sdk-native")/"sysroot/usr/include"}"
    else
      system "make"
    end
    system "make", "install",
           "PREFIX=#{prefix}",
           "LIBDIR=#{lib}",
           "SBINDIR=#{sbin}",
           "CONF_USR_DIR=#{etc}/iproute2",
           "CONF_ETC_DIR=#{pkgetc}",
           "NETNS_RUN_DIR=#{var}/run/netns",
           "NETNS_ETC_DIR=#{etc}/netns",
           "ARPDDIR=#{var}/lib/arpd",
           "KERNEL_INCLUDE=#{OS.ohos? ? formula_opt_prefix("ohos-sdk-native")/"sysroot/usr/include" : include}",
           "DBM_INCLUDE=#{include}"
  end

  test do
    output = shell_output("#{sbin}/ip addr").strip
    assert_match "link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00", output
  end
end
