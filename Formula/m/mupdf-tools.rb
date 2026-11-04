class MupdfTools < Formula
  desc "Lightweight PDF and XPS viewer"
  homepage "https://mupdf.com/"
  url "https://mupdf.com/downloads/archive/mupdf-1.28.5-source.tar.gz"
  sha256 "98a5c10cda20c3992cdf76ff6b2a1149c32bd79cc796d3f703230b1185b7e934"
  license "AGPL-3.0-or-later"
  head "git://git.ghostscript.com/mupdf.git", branch: "master"

  livecheck do
    formula "mupdf"
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f0e68d86a4d74b6ab23c7fcde5dff3f001731babbb5e7a544b51ead3689f492f"
  end

  conflicts_with "mupdf", because: "mupdf and mupdf-tools install the same binaries"

  deny_network_access!

  def install
    if OS.ohos?
      # OHOS links with ld.lld, which does not support GNU ld's `-b binary`.
      # Use MuPDF's portable generated-C fallback for the embedded resources.
      system "make", "install",
             "build=release",
             "verbose=yes",
             "HAVE_X11=no",
             "HAVE_GLUT=no",
             "CC=#{ENV.cc}",
             "prefix=#{prefix}",
             "HAVE_OBJCOPY=no"
    else
      system "make", "install",
             "build=release",
             "verbose=yes",
             "HAVE_X11=no",
             "HAVE_GLUT=no",
             "CC=#{ENV.cc}",
             "prefix=#{prefix}"
    end

    # Symlink `mutool` as `mudraw` (a popular shortcut for `mutool draw`).
    bin.install_symlink bin/"mutool" => "mudraw"
    man1.install_symlink man1/"mutool.1" => "mudraw.1"
  end

  test do
    assert_match "Homebrew test", shell_output("#{bin}/mudraw -F txt #{test_fixtures("test.pdf")}")
  end
end
