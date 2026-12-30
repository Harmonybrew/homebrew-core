class Pod2man < Formula
  desc "Perl documentation generator"
  homepage "https://www.eyrie.org/~eagle/software/podlators/"
  url "https://archives.eyrie.org/software/perl/podlators-v6.1.1.tar.xz"
  sha256 "a28027ac17848912ab2b14544fd457e28269e7b3f8423d72526556f9779b1807"
  license any_of: ["Artistic-1.0-Perl", "GPL-1.0-or-later"]

  livecheck do
    url "https://archives.eyrie.org/software/perl/"
    regex(/href=.*?podlators[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0b409bceabc1b12dd9c294a6a0a92493e11e1d03e46da1ccf1b07108f3fa793f"
  end

  keg_only "it conflicts with the pod2man that ships with Perl"

  # HarmonyOS PC has no system perl, so use the brewed perl formula.
  depends_on "perl" if OS.ohos?

  resource "Pod::Simple" do
    url "https://cpan.metacpan.org/authors/id/K/KH/KHW/Pod-Simple-3.45.tar.gz"
    sha256 "8483bb95cd3e4307d66def092a3779f843af772482bfdc024e3e00d0c4db0cfa"
  end

  def install
    resource("Pod::Simple").stage do
      system "perl", "Makefile.PL", "INSTALL_BASE=#{libexec}"
      system "make"
      system "make", "install"
    end
    ENV.prepend_path "PERL5LIB", libexec/"lib/perl5"

    system "perl", "Makefile.PL", "INSTALL_BASE=#{prefix}",
                   "INSTALLSITEMAN1DIR=#{man1}", "INSTALLSITEMAN3DIR=#{man3}"
    system "make"
    system "make", "install"
    bin.env_script_all_files libexec/"bin", PERL5LIB: "#{lib}/perl5:#{libexec}/lib/perl5"

    # OHOS-specific: use the brewed perl so the installed scripts do not point at
    # the build machine's absolute perl path.
    # Rewrite the perl shebang so the installed scripts use the Homebrew perl
    # instead of the absolute perl path baked in at build time (which may not
    # exist on the install machine).
    if OS.ohos?
      perl_bin = Formula["perl"].opt_bin/"perl"
      libexec.glob("bin/*").each do |cmd|
        next unless cmd.file? && cmd.executable?
        inreplace cmd, %r{^#!.*perl\b}, "#!#{perl_bin}"
      end
    end
  end

  test do
    (testpath/"test.pod").write "=head2 Test heading\n"
    manpage = shell_output("#{bin}/pod2man #{testpath}/test.pod")
    assert_match '.SS "Test heading"', manpage
    assert_match "Pod::Man v#{version}", manpage
  end
end
