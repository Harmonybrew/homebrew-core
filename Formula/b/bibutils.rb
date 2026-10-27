class Bibutils < Formula
  desc "Bibliography conversion utilities"
  homepage "https://sourceforge.net/p/bibutils/home/Bibutils/"
  url "https://downloads.sourceforge.net/project/bibutils/bibutils_7.2_src.tgz"
  sha256 "6e028aef1e8a6b3e5acef098584a7bb68708f35cfe74011b341c11fea5e4b5c3"
  license "GPL-2.0-only"
  revision 1

  livecheck do
    url :stable
    regex(%r{url=.*?/bibutils[._-]v?(\d+(?:\.\d+)+)[._-]src\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "82ca3ebb6b34000884634b55919bf6033d50acf6ec5d1cd4c4c692d8a7f4f33a"
  end

  # OpenHarmony: nbibout_initparams does not initialize the assemblef function
  # pointer, leaving it with a garbage stack value. On platforms where the
  # stack is zeroed this is harmless, but on OpenHarmony the non-zero value
  # causes bibl_writefp to call the garbage pointer, crashing xml2nbib (SIGSEGV).
  if OS.ohos?
    patch do
      file "Patches/bibutils/0001-fix-uninitialized-assemblef-in-nbibout.patch"
    end
  end

  def install
    system "./configure", "--install-dir", bin,
                          "--install-lib", lib
    system "make", "install", "CC=#{ENV.cc}"
  end

  test do
    (testpath/"test.bib").write <<~BIBTEX
      @article{Homebrew,
          title   = {Something},
          author  = {Someone},
          journal = {Something},
          volume  = {1},
          number  = {2},
          pages   = {3--4}
      }
    BIBTEX

    system bin/"bib2xml", "test.bib"
  end
end
