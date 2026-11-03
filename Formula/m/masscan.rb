class Masscan < Formula
  desc "TCP port scanner, scans entire Internet in under 5 minutes"
  homepage "https://github.com/robertdavidgraham/masscan/"
  url "https://github.com/robertdavidgraham/masscan/archive/refs/tags/1.3.2.tar.gz"
  sha256 "0363e82c07e6ceee68a2da48acd0b2807391ead9a396cf9c70b53a2a901e3d5f"
  license "AGPL-3.0-only"
  head "https://github.com/robertdavidgraham/masscan.git", branch: "master"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2594b0c1f86e189c3955058c7f997e4d81d328052b25c7c3a2ced97489a594a4"
  end

  if OS.ohos?
    # OHOS's musl-based SDK libc lacks the GNU getservbyport_r() and
    # pthread_setaffinity_np() extensions; use the portable equivalents.
    patch do
      file "Patches/masscan/0001-ohos-musl-libc-compat.patch"
    end

    # OHOS has no system libpcap, which masscan loads dynamically at runtime.
    depends_on "libpcap"
  end

  deny_network_access!

  def install
    system "make"
    bin.install "bin/masscan"
  end

  test do
    assert_match "ports =", shell_output("#{bin}/masscan --echo")
  end
end
