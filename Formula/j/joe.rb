class Joe < Formula
  desc "Full featured terminal-based screen editor"
  homepage "https://joe-editor.sourceforge.io/"
  url "https://downloads.sourceforge.net/project/joe-editor/JOE%20sources/joe-4.8/joe-4.8.tar.gz"
  sha256 "6995b28ee20dcdbbcb5a45a4c110642dc96d67748aea27450c74cdb4dd07cc20"
  license "GPL-1.0-or-later"

  livecheck do
    url :stable
    regex(%r{url=.*?/joe[._-]v?(\d+(?:\.\d+)+)\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "cb9596bf8ec63d86dfcfdb02cd2d6e999276fbeab1f104051a0cce665468951b"
  end

  conflicts_with "jupp", because: "both install the same binaries"

  if OS.ohos?
    # OpenHarmony's libc declares the stdio streams as const-qualified, so
    # joe cannot assign a new FILE pointer to stdin after reopening /dev/tty.
    patch do
      file "Patches/joe/0001-ohos-stdin-const.patch"
    end
  end

  def install
    # fix implicit declaration errors https://sourceforge.net/p/joe-editor/bugs/408/
    inreplace "joe/tty.c", "#include \"types.h\"", "#include \"types.h\"\n#include <util.h>" if OS.mac?

    system "./configure", "--prefix=#{prefix}"
    system "make", "install"
  end

  test do
    assert_match "Joe's Own Editor v#{version}", shell_output("TERM=tty #{bin}/joe -help")
  end
end
