class NetTools < Formula
  desc "Linux networking base tools"
  homepage "https://sourceforge.net/projects/net-tools/"
  url "https://downloads.sourceforge.net/project/net-tools/net-tools-2.10.tar.xz"
  sha256 "b262435a5241e89bfa51c3cabd5133753952f7a7b7b93f32e08cb9d96f580d69"
  license "GPL-2.0-or-later"
  revision 1

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "80ac65bccdc19eb5efea293ef495339b0ff2a4e72eeef26b18dce564e9c353d3"
  end

  depends_on "libdnet"
  depends_on :linux

  def install
    # OHOS uses musl, which does not provide the legacy rindex(3); use strrchr instead.
    if OS.ohos?
      inreplace "hostname.c", "rindex", "strrchr"
      inreplace "netstat.c", "rindex", "strrchr"
    end

    # Support non-interactive configuration
    inreplace "configure.sh", "IFS='@' read ans || exit 1", ""

    system "make", "config"
    system "make"
    system "make", "DESTDIR=#{prefix}", "install"
  end

  test do
    assert_match "Kernel Interface table", shell_output("#{bin}/netstat -i")
  end
end
