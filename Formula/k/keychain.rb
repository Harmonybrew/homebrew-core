class Keychain < Formula
  include Language::Python::Virtualenv

  desc "User-friendly front-end to ssh-agent(1)"
  homepage "https://www.funtoo.org/Keychain"
  url "https://github.com/danielrobbins/keychain/archive/refs/tags/3.0.12.tar.gz"
  sha256 "49319f3d8468635577ae63488f1c820b79facec5bb4269c1d8022f05b3764165"
  license "GPL-3.0-only"
  head "https://github.com/danielrobbins/keychain.git", branch: "master"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "fd537151dc8861941c7b6846d4e60c5620b011f1c0e40d2d11bf9ac29c6f74db"
  end

  # OpenHarmony base images do not ship ssh-agent(1), which keychain needs at runtime.
  depends_on "openssh" if OS.ohos?
  depends_on "python@3.15"

  def install
    virtualenv_install_with_resources
  end

  test do
    system bin/"keychain"
    hostname = shell_output("hostname").chomp
    assert_match "SSH_AGENT_PID", File.read(testpath/".keychain/#{hostname}-sh")
    system bin/"keychain", "--stop", "mine"
  end
end
