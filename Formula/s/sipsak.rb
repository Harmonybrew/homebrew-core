class Sipsak < Formula
  desc "SIP Swiss army knife"
  homepage "https://github.com/nils-ohlmeier/sipsak/"
  url "https://github.com/nils-ohlmeier/sipsak/releases/download/0.9.8.1/sipsak-0.9.8.1.tar.gz"
  sha256 "c6faa022cd8c002165875d4aac83b7a2b59194f0491802924117fc6ac980c778"
  license "GPL-2.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "420a86434b4e978819440ac195f164f44cf471eabfdc91557ba28b6622d13150"
  end

  depends_on "openssl@4"

  def install
    ENV.append "CFLAGS", "-std=gnu89"

    if OS.ohos?
      # musl libc only declares strcasestr() in <string.h> when _GNU_SOURCE is defined.
      ENV.append "CFLAGS", "-D_GNU_SOURCE"
    end

    system "./configure", "--disable-debug",
                          "--disable-dependency-tracking",
                          "--prefix=#{prefix}",
                          "--mandir=#{man}"
    system "make", "install"
  end

  test do
    system bin/"sipsak", "-V"
  end
end
