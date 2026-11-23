class Miniupnpc < Formula
  desc "UPnP IGD client library and daemon"
  homepage "http://miniupnp.free.fr/"
  url "https://miniupnp.tuxfamily.org/files/download.php?file=miniupnpc-2.3.5.tar.gz"
  mirror "http://miniupnp.free.fr/files/miniupnpc-2.3.5.tar.gz"
  sha256 "b9a1e57233216c5f62572de6d628e73e910f50cdb71e9c0eb89b169ce154d256"
  license "BSD-3-Clause"
  compatibility_version 1
  head "https://github.com/miniupnp/miniupnp.git", branch: "master"

  # We only match versions with only a major/minor since versions like 2.1 are
  # stable and versions like 2.1.20191224 are unstable/development releases.
  livecheck do
    url "https://miniupnp.tuxfamily.org/files/"
    regex(/href=.*?miniupnpc[._-]v?(\d+\.\d+(?>.\d{1,7})*)\.t/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "eb77e686428df62427ce3868db56aa4ee4b3db1f5ed158c587ddb19eb3bd6b8e"
  end

  deny_network_access!

  def install
    # When building from head we have to cd into the miniupnpc directory
    build_dir = build.head? ? "miniupnpc" : "."

    system "make", "-C", build_dir, "INSTALLPREFIX=#{prefix}", "install"
  end

  test do
    # `No IGD UPnP Device` on CI
    output = shell_output("#{bin}/upnpc -l 2>&1", 1)
    assert_match "No IGD UPnP Device found on the network !", output

    output = shell_output("#{bin}/upnpc --help 2>&1")
    assert_match version.to_s, output
  end
end
