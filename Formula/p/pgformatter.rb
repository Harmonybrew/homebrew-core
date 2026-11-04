class Pgformatter < Formula
  desc "PostgreSQL syntax beautifier"
  homepage "https://sqlformat.darold.net/"
  url "https://github.com/darold/pgFormatter/archive/refs/tags/v5.11.tar.gz"
  sha256 "563619e13294b3db55d7a98a761786024ea3609d007fa94654a69a7346b8fd67"
  license "PostgreSQL"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6569108083bb2b0af7ceeb9825d8b58ed7a44208c3f2ae6402a3983b2604b550"
  end

  def install
    if OS.ohos?
      # The OHOS system Perl installs below its own /opt prefix and ships with
      # man installation disabled, so force the /usr/local layout expected below.
      ENV["PERL_MM_OPT"] = "INSTALL_BASE=/usr/local " \
                           "INSTALLSITEMAN1DIR=/usr/local/man/man1 " \
                           "INSTALLSITEMAN3DIR=/usr/local/man/man3 " \
                           "MAN1EXT=1"
    end

    system "perl", "Makefile.PL", "DESTDIR=.", "MAN1EXT=1"
    system "make", "install"

    if OS.linux?
      # Move man pages to share directory so they will be linked correctly on Linux
      mkdir "usr/local/share"
      mv "usr/local/man", "usr/local/share"
    end

    prefix.install (buildpath/"usr/local").children
    (libexec/"lib").install "blib/lib/pgFormatter"
    libexec.install bin/"pg_format"
    bin.install_symlink libexec/"pg_format"

    # Build an `:all` bottle
    if OS.ohos?
      # OHOS Perl installs modules under lib/perl5 and only a man1 page.
      chmod 0755, [bin, share, share/"man", man1]
    else
      rm_r share/"perl" if OS.linux?
      chmod 0755, [bin, share, share/"man", man1, man3] # permissions match
    end
  end

  test do
    test_file = (testpath/"test.sql")
    test_file.write("SELECT * FROM foo")
    system bin/"pg_format", test_file
  end
end
