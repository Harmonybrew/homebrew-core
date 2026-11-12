class Keychain < Formula
  include Language::Python::Virtualenv

  desc "User-friendly front-end to ssh-agent(1)"
  homepage "https://www.funtoo.org/Keychain"
  url "https://github.com/danielrobbins/keychain/archive/refs/tags/3.0.10.tar.gz"
  sha256 "9e2b68016faa6eef0f67584aa5f2889bcff71369b9246251095dc38fb839d035"
  license "GPL-3.0-only"
  head "https://github.com/danielrobbins/keychain.git", branch: "master"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "fe1fd13ad844ebab9495f493f48c03c6bf717d4e9a0f049246a531be3f8d96bc"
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
