class SshCopyId < Formula
  desc "Add a public key to a remote machine's authorized_keys file"
  homepage "https://www.openssh.com/"
  url "https://cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-10.6p1.tar.gz"
  mirror "https://cloudflare.cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-10.6p1.tar.gz"
  version "10.6p1"
  sha256 "a9dc9565dffe8640f64d863cd29a32bc4a3dbdec0566a7fc44c5d6ee767d5f39"
  license "SSH-OpenSSH"
  revision 1
  head "https://github.com/openssh/openssh-portable.git", branch: "master"

  livecheck do
    formula "openssh"
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5b4ac09bdda82846f0dd99bba6f04fdbe97433f4e3de64b3582f0d9eb781a3cc"
  end

  keg_only :provided_by_macos

  if OS.ohos?
    # hmfs cannot apply the script's later chmod to a directory whose mapped
    # owner is not the shell uid, so preserve group access when creating it.
    patch do
      file "Patches/ssh-copy-id/0001-openharmony-scratch-dir.patch"
    end
  end

  def install
    bin.install "contrib/ssh-copy-id"
    man1.install "contrib/ssh-copy-id.1"
  end

  test do
    output = shell_output("#{bin}/ssh-copy-id -h 2>&1", 1)
    assert_match "identity_file", output
    assert_match "umask 007 && mktemp", (bin/"ssh-copy-id").read if OS.ohos?
  end
end
