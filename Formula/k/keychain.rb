class Keychain < Formula
  include Language::Python::Virtualenv

  desc "User-friendly front-end to ssh-agent(1)"
  homepage "https://www.funtoo.org/Keychain"
  url "https://github.com/danielrobbins/keychain/archive/refs/tags/3.0.11.tar.gz"
  sha256 "e5db14dd44caab2b479c00a7b3e2ce801d7ef6577a8bbf4f5295cd238da86115"
  license "GPL-3.0-only"
  head "https://github.com/danielrobbins/keychain.git", branch: "master"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ef3aca9ebd4cc9395d24f9f8d03cc209e2c2cbd41c936d9a8a69e2855d03231d"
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
