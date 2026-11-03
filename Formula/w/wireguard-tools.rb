class WireguardTools < Formula
  desc "Tools for the WireGuard secure network tunnel"
  homepage "https://www.wireguard.com/"
  # Using git checkout as snapshot archives have previously changed from server updates
  # https://github.com/Homebrew/homebrew-core/pull/290649#issuecomment-5654421778
  url "https://git.zx2c4.com/wireguard-tools.git",
      tag:      "v1.0.20260223",
      revision: "49ce333da02056ae7b22ee2aeb6afe8aaed79b19"
  license "GPL-2.0-only"
  head "https://git.zx2c4.com/wireguard-tools.git", branch: "master"

  livecheck do
    url :head
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "43d0198162f6cc7c51ee384eac70319211c5c4520972c3e1e663106c16b54d98"
  end

  depends_on "wireguard-go"

  on_macos do
    depends_on "bash" # Bash 4+
  end

  def install
    if HOMEBREW_PREFIX.to_s != HOMEBREW_DEFAULT_PREFIX
      inreplace ["src/completion/wg-quick.bash-completion", "src/wg-quick/darwin.bash"],
                " /usr/local/etc/wireguard", "\\0 #{etc}/wireguard"
    end

    system "make", "-C", "src",
                         "BASHCOMPDIR=#{bash_completion}",
                         "WITH_BASHCOMPLETION=yes",
                         "WITH_WGQUICK=yes",
                         "WITH_SYSTEMDUNITS=no",
                         "PREFIX=#{prefix}",
                         "SYSCONFDIR=#{etc}",
                         "install"
  end

  test do
    system bin/"wg", "help"
  end
end
