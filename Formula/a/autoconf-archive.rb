class AutoconfArchive < Formula
  desc "Collection of over 500 reusable autoconf macros"
  homepage "https://savannah.gnu.org/projects/autoconf-archive/"
  url "https://ftpmirror.gnu.org/autoconf-archive/autoconf-archive-2026.12.26.tar.xz"
  mirror "https://ftp.gnu.org/gnu/autoconf-archive/autoconf-archive-2026.12.26.tar.xz"
  sha256 "82195c897bde411400d15addbf7c6df8c39237e3ae324b336f1beaf3b47349a9"
  license "GPL-3.0-or-later"
  compatibility_version 1

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5b59f64c6bf5de06ef141bb2fae7ce8b7fe3ea73620e16bcc27ce583af840e26"
  end

  # autoconf-archive is useless without autoconf
  depends_on "autoconf"

  deny_network_access!

  def install
    system "./configure", *std_configure_args
    system "make", "install"
  end

  test do
    (testpath/"configure.ac").write <<~M4
      AC_INIT([test], [0.1])
      AX_CHECK_ENABLE_DEBUG
      AC_OUTPUT
    M4

    system formula_opt_bin("autoconf")/"autoconf", "configure.ac"
    assert_path_exists testpath/"autom4te.cache"
  end
end
