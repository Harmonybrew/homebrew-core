class Cdrtools < Formula
  desc "CD/DVD/Blu-ray premastering and recording software"
  homepage "https://cdrtools.sourceforge.net/private/cdrecord.html"
  url "https://downloads.sourceforge.net/project/cdrtools/alpha/cdrtools-3.02a09.tar.gz"
  mirror "https://fossies.org/linux/misc/cdrtools-3.02a09.tar.gz"
  sha256 "c7e4f732fb299e9b5d836629dadf5512aa5e6a5624ff438ceb1d056f4dcb07c2"
  license "CDDL-1.0"

  livecheck do
    # For 3.0.2a we are temporarily using the "alpha" due to a long wait for release.
    # This can go back to "url :stable" later
    url "https://downloads.sourceforge.net/project/cdrtools/alpha"
    regex(%r{url=.*?/cdrtools[._-]v?(\d+(?:\.\d+)+(a\d\d)?)\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "50e6182a18fba093125679602720c88c349ff6f831314863cfb0dace368d2d3b"
  end

  depends_on "smake" => :build

  conflicts_with "dvdrtools",
    because: "both dvdrtools and cdrtools install binaries by the same name"

  def install
    # Fix for newer clang
    ENV.append_to_cflags "-Wno-implicit-int" if DevelopmentTools.clang_build_version >= 1403
    ENV.append_to_cflags "-Wno-implicit-function-declaration"

    # Speed-up the build by skipping the compilation of the profiled libraries.
    # This could be done by dropping each occurrence of *_p.mk from the definition
    # of MK_FILES in every lib*/Makefile. But it is much easier to just remove all
    # lib*/*_p.mk files. The latter method produces warnings but works fine.
    rm(Dir["lib*/*_p.mk"])
    # CFLAGS is required to work around autoconf breakages as of 3.02a
    if OS.ohos?
      # OHOS has no "bin" group, so install as root:root.
      system "smake", "INS_BASE=#{prefix}", "INS_RBASE=#{prefix}",
             "CFLAGS=#{ENV.cflags}", "INSUSR=root", "INSGRP=root",
             "install"
    else
      system "smake", "INS_BASE=#{prefix}", "INS_RBASE=#{prefix}",
             "CFLAGS=#{ENV.cflags}",
             "install"
    end
    # cdrtools tries to install some generic smake headers, libraries and
    # manpages, which conflict with the copies installed by smake itself
    rm_r(include/"schily")
    %w[libschily.a libdeflt.a libfind.a].each do |file|
      (lib/file).unlink
    end
    rm_r(man5)
  end

  test do
    system bin/"cdrecord", "-version"
    system bin/"cdda2wav", "-version"
    date = shell_output("date")
    mkdir "subdir" do
      (testpath/"subdir/testfile.txt").write(date)
      system bin/"mkisofs", "-r", "-o", "../test.iso", "."
    end
    assert_path_exists testpath/"test.iso"
    system bin/"isoinfo", "-R", "-i", "test.iso", "-X"
    assert_path_exists testpath/"testfile.txt"
    assert_equal date, File.read("testfile.txt")
  end
end
