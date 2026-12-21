class XCmd < Formula
  desc "Bootstrap 1000+ command-line tools in seconds"
  homepage "https://x-cmd.com"
  url "https://github.com/x-cmd/x-cmd/archive/refs/tags/v0.11.0.tar.gz"
  sha256 "90f4160c07d938eff5c491d5453d10bc02148ef36186a1400f39ba1b3a725324"
  license all_of: ["Apache-2.0", "MIT", "BSD-3-Clause"]
  head "https://github.com/x-cmd/x-cmd.git", branch: "X"

  livecheck do
    url :stable
    strategy :github_releases
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3bcaf8f1cca0968b4159bf0187e7713a488343e0e774815ed4c0e25128ec0434"
  end

  # OHOS ships mksh as /bin/sh. Upstream only recognizes pdksh's KSH_VERSION
  # and aborts with "Unsupported this shell"; mksh is a pdksh derivative, so
  # let it use the existing ksh code path.
  if OS.ohos?
    patch do
      file "Patches/x-cmd/0001-ohos-mksh-support.patch"
    end
  end

  def install
    prefix.install Dir.glob("*")
    prefix.install Dir.glob(".x-cmd")
    inreplace prefix/"mod/x-cmd/lib/bin/x-cmd", "/opt/homebrew/Cellar/x-cmd/latest", prefix.to_s
    bin.install prefix/"mod/x-cmd/lib/bin/x-cmd"
  end

  test do
    assert_match "Welcome to x-cmd", shell_output("#{bin}/x-cmd 2>&1")
    assert_match "hello", shell_output("#{bin}/x-cmd cowsay hello")
  end
end
