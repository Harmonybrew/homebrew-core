class Libdap < Formula
  desc "Framework for scientific data networking"
  homepage "https://www.opendap.org/"
  url "https://www.opendap.org/pub/source/libdap-3.21.1.tar.gz"
  sha256 "1f6c084bdbf2686121f9b2f5e767275c1e37d9ccf67c8faabc762389f95a0c38"
  license "LGPL-2.1-or-later"

  livecheck do
    url "https://www.opendap.org/pub/source/"
    regex(/href=.*?libdap[._-]v?(\d+(?:[.-]\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7eddd9a915c1cfd45bf7ec095fa5ef88dee36d3b9991b7db3bfef410a98af7b5"
  end

  head do
    url "https://github.com/OPENDAP/libdap4.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build
  end

  depends_on "bison" => :build
  depends_on "pkgconf" => :build
  depends_on "libxml2"

  uses_from_macos "flex" => :build
  uses_from_macos "curl"

  on_linux do
    depends_on "libtirpc"
    depends_on "util-linux"
  end

  if OS.ohos?
    # groff and col are not available on OHOS. The bundled manual pages are
    # documentation only, so skip rendering them instead of adding groff.
    patch do
      file "Patches/libdap/0001-ohos-skip-man-pages.patch"
    end

    # OHOS does not provide pthread_cancel, which gnulib's weak symbol probe
    # uses to decide whether pthreads are available. Pthreads are always part
    # of libc on OHOS, so treat them as in use unconditionally.
    patch do
      file "Patches/libdap/0002-ohos-no-pthread-cancel.patch"
    end
  end

  def install
    # Work around illegal instruction in test_simple_3_error_1 on arm linux
    check_args = ["CXX=#{ENV.cxx} -fno-stack-protector"] if OS.linux? && Hardware::CPU.arm?

    system "autoreconf", "--force", "--install", "--verbose" if build.head?
    system "./configure", "--with-included-regex", *std_configure_args
    system "make"
    system "make", "check", *check_args
    system "make", "install"
  end

  test do
    # Versions like `1.2.3-4` with a suffix appear as `1.2.3` in the output, so
    # we have to remove the suffix (if any) from the formula version to match.
    assert_match version.to_s.sub(/-\d+$/, ""), shell_output("#{bin}/dap-config --version")
  end
end
