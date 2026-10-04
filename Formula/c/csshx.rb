class Csshx < Formula
  desc "Cluster ssh tool for Terminal.app"
  homepage "https://github.com/brockgr/csshx"
  url "https://storage.googleapis.com/google-code-archive-downloads/v2/code.google.com/csshx/csshX-0.74.tgz"
  mirror "https://distfiles.macports.org/csshX/csshX-0.74.tgz"
  sha256 "eaa9e52727c8b28dedc87398ed33ffa2340d6d0f3ea9d261749c715cb7a0e9c8"
  # same terms as Perl
  license any_of: ["Artistic-1.0-Perl", "GPL-1.0-or-later"]
  revision 1
  head "https://github.com/brockgr/csshx.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4c443c9d8b28256f8f217afbefd0dd30d675ae8b3a05f93b035327b0fcc9b96f"
  end

  def install
    bin.install "csshX"
    # HarmonyOS images lack /usr/bin/perl, so resolve perl through PATH instead.
    inreplace bin/"csshX", "#!/usr/bin/perl", "#!/usr/bin/env perl" if OS.ohos?
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/csshX --version 2>&1", 2)
  end
end
