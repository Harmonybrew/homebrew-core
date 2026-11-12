class Chkrootkit < Formula
  desc "Rootkit detector"
  homepage "https://www.chkrootkit.org/"
  url "ftp://ftp.chkrootkit.org/pub/seg/pac/chkrootkit-0.60.tar.gz"
  mirror "https://fossies.org/linux/misc/chkrootkit-0.60.tar.gz"
  sha256 "bf43d227f99d6d9dd28c629a4e5f85d6a5de3cf83010feba5a04f4e1c5c5de28"
  license "GPL-2.0-or-later"

  livecheck do
    url :homepage
    regex(/href=.*?download[^>]*>chkrootkit v?(\d+(?:\.\d+)+[a-z]?)/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5ec34edbc93cb8bcc635148ea84e281fc8079159526e13bcb619fe808473b931"
  end

  if OS.ohos?
    # OpenHarmony's sysroot keeps linux/if.h outside /usr/include, so the
    # 0.60 Makefile takes its broken non-Linux branch for ifpromisc.
    patch do
      file "Patches/chkrootkit/0001-fix-ifpromisc-build.patch"
    end
  end

  def install
    ENV.deparallelize

    # 0.60 ships prebuilt aarch64 Linux binaries that make would otherwise
    # keep instead of rebuilding for the target toolchain.
    system "make", "clean"

    # Fix compile with newer Clang
    ENV.append_to_cflags "-Wno-implicit-function-declaration" if DevelopmentTools.clang_build_version >= 1403

    system "make", "CC=#{ENV.cc}", "CFLAGS=#{ENV.cflags}",
                   "STATIC=", "sense", "all"

    bin.install Dir[buildpath/"*"].select { |f| File.executable? f }
    doc.install %w[README README.chklastlog README.chkwtmp]
  end

  test do
    (testpath/"sample").write "\0homebrew\0chkrootkit\0"
    assert_equal "homebrew\nchkrootkit\n", shell_output("#{bin}/strings-static -a sample")
  end
end
