class Charm < Formula
  desc "Tool for managing Juju Charms"
  homepage "https://github.com/juju/charmstore-client"
  url "https://github.com/juju/charmstore-client/archive/refs/tags/v2.5.2.tar.gz"
  sha256 "3dd52c9a463bc09bedb3a07eb0977711aec77611b9c0d7f40cd366a66aa2ca03"
  license "GPL-3.0-only"
  head "https://github.com/juju/charmstore-client.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4bfe2ceafec5b1a827e8e20a0a1b13a5f6f2ea1ba0245a49a2aa65a017ef82e7"
  end

  depends_on "breezy" => :build
  # Go 1.27 dropped bzr support: https://github.com/golang/go/issues/78090
  depends_on "go@1.26" => :build

  deny_network_access!

  def fetch
    # Charm requires bzr (bazaar vcs) for fetching launchpad.net/lpad Go module.
    ENV["GOVCS"] = "launchpad.net:bzr"
    if OS.ohos?
      # launchpad.net is unreachable from OpenHarmony build networks, so resolve
      # the bzr-only module through a proxy that still mirrors it.
      ENV["GOPROXY"] = "https://proxy.golang.org,https://goproxy.cn,direct"
    end
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args, "./cmd/charm"
  end

  test do
    assert_match "show-plan           - show plan details", shell_output("#{bin}/charm 2>&1")

    assert_match "ERROR missing plan url", shell_output("#{bin}/charm show-plan 2>&1", 2)
  end
end
