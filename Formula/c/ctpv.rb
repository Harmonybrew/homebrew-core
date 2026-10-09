class Ctpv < Formula
  desc "Image previews for lf file manager"
  homepage "https://www.nikitaivanov.com/man1/ctpv"
  url "https://github.com/NikitaIvanovV/ctpv/archive/refs/tags/v1.1.tar.gz"
  sha256 "29e458fbc822e960f052b47a1550cb149c28768615cc2dddf21facc5c86f7463"
  license "MIT"
  revision 1

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "66c2aabbe3c4f1905373e9f2cda5ad9ce2d1fd7f3e1f6e1983f5f4af9dffc1e1"
  end

  depends_on "libmagic"
  depends_on "openssl@4"

  # The OHOS toolchain reports `clang_build_version` as `15.0.4`, which the
  # upstream `fails_with` guard mis-reads as an ancient clang and refuses to build.
  fails_with :clang do
    build 1300
    cause "Requires Clang 14 or later"
  end unless OS.ohos?

  def install
    # Workaround for arm64 linux, issue ref: https://github.com/NikitaIvanovV/ctpv/issues/101
    ENV.append_to_cflags "-fsigned-char" if OS.linux? && Hardware::CPU.arm?

    system "make", "PREFIX=#{prefix}", "install"
  end

  test do
    file = test_fixtures("test.diff")
    output = shell_output("#{bin}/ctpv #{file}").gsub(/\e\[[\d;]*m/, "")
    assert_match shell_output("cat #{file}"), output
  end
end
