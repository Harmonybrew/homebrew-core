class SshCopyId < Formula
  desc "Add a public key to a remote machine's authorized_keys file"
  homepage "https://www.openssh.com/"
  url "https://cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-10.6p2.tar.gz"
  mirror "https://cloudflare.cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-10.6p2.tar.gz"
  version "10.6p2"
  sha256 "9ae44872090cf2f06b3cf9ff147e7f16f309671340763ed2f99248398ae29d5b"
  license "SSH-OpenSSH"
  head "https://github.com/openssh/openssh-portable.git", branch: "master"

  livecheck do
    formula "openssh"
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6b8306185fa58008a37a54a16010387e631f65460fc1e3b1cffe04249640569b"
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
