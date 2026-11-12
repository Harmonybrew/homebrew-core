class Libnftnl < Formula
  desc "Netfilter library providing interface to the nf_tables subsystem"
  homepage "https://netfilter.org/projects/libnftnl/"
  url "https://www.netfilter.org/pub/libnftnl/libnftnl-1.3.2.tar.xz"
  sha256 "c97abc3409f8fa396b4462b2bb7f147a3a47a4ddc97cfa0b2f18890c9cfde8b0"
  license "GPL-2.0-or-later"
  compatibility_version 1

  livecheck do
    url "https://www.netfilter.org/projects/libnftnl/downloads.html"
    regex(/href=.*?libnftnl[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3f5b293b15e269d309c12ee517094ebf07c1a14bdb85a8ee8c9a7c76453c1012"
  end

  depends_on "pkgconf" => [:build, :test]
  depends_on "libmnl"
  depends_on :linux

  allow_network_access! :test

  def install
    ENV.append "CPPFLAGS", "-D__MUSL__" if OS.ohos?

    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
    pkgshare.install "examples"
    # OHOS's configure records the real system linker path (`/usr/bin/ld`)
    # instead of the Homebrew shims path, so there is no shims reference to
    # replace and the upstream `inreplace` must be skipped there.
    unless OS.ohos?
      inreplace pkgshare/"examples/Makefile", Superenv.shims_path/"ld", "ld"
    end
  end

  test do
    flags = shell_output("pkgconf --cflags --libs libnftnl libmnl").chomp.split
    flags << "-D__MUSL__" if OS.ohos?
    system ENV.cc, pkgshare/"examples/nft-set-get.c", "-o", "nft-set-get", *flags
    assert_match "error: Operation not permitted", shell_output("./nft-set-get inet 2>&1", 1)
  end
end
