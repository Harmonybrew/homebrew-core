class Enscript < Formula
  desc "Convert text to Postscript, HTML, or RTF, with syntax highlighting"
  homepage "https://www.gnu.org/software/enscript/"
  url "https://ftpmirror.gnu.org/enscript/enscript-1.6.6.tar.gz"
  mirror "https://ftp.gnu.org/gnu/enscript/enscript-1.6.6.tar.gz"
  sha256 "6d56bada6934d055b34b6c90399aa85975e66457ac5bf513427ae7fc77f5c0bb"
  license "GPL-3.0-or-later"
  head "https://git.savannah.gnu.org/git/enscript.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "303e1bfa468970ad32efeb2b707c3e4e58e21aba5c0379d3faf94c261005cf70"
  end

  on_macos do
    depends_on "gettext"
  end

  conflicts_with "cspice", because: "both install `states` binaries"

  # Fix implicit declarations of strcmp, strncmp, strlen when compiling compat/getopt.c
  patch :p0 do
    url "https://raw.githubusercontent.com/macports/macports-ports/a24179380383ebda2ad9209f958ef8dd4ce7354d/print/enscript/files/patch-string_h.diff"
    sha256 "0238849f8b78777b30cf2043d19d866ff722992225926440e925a4e49d3ae5a8"
    type :unofficial
    resolves "https://savannah.gnu.org/bugs/?64307"
  end

  deny_network_access!

  def install
    if OS.ohos?
      # OHOS uses musl libc, which does not provide pthread_cancel(). The
      # bundled GNU gettext intl code probes for it and fails to compile, so
      # disable the optional NLS support instead of patching vendored gettext.
      system "./configure", "--disable-nls", *std_configure_args
    else
      system "./configure", *std_configure_args
    end
    system "make", "install"
  end

  test do
    assert_match "GNU Enscript #{version}", shell_output("#{bin}/enscript -V")

    (testpath/"test.txt").write "Hello world!"
    output = shell_output("#{bin}/enscript test.txt --language=html --output=-")
    assert_match(%r{<[Pp][Rr][Ee]>\s*Hello world!\s*</[Pp][Rr][Ee]>}, output)
  end
end
