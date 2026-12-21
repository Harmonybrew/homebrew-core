class Gsasl < Formula
  desc "SASL library command-line interface"
  homepage "https://www.gnu.org/software/gsasl/"
  url "https://ftpmirror.gnu.org/gnu/gsasl/gsasl-2.2.5.tar.gz"
  mirror "https://ftp.gnu.org/gnu/gsasl/gsasl-2.2.5.tar.gz"
  sha256 "df945124890583b92d7d3b9703f2cfa9a7ee6c48118352a4009b5165f6216dbe"
  license "GPL-3.0-or-later"
  compatibility_version 1

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "62243f79bf590fa71a0dfc3f4b68e8e9dad1d70dc1e35257998739f3046d5d82"
  end

  depends_on "libgcrypt"

  on_macos do
    depends_on "gettext"
  end

  def install
    system "./configure", "--with-gssapi-impl=mit", *std_configure_args
    system "make", "install"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/gsasl --version")
  end
end
