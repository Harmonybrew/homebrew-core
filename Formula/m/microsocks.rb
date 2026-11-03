class Microsocks < Formula
  desc "Tiny, portable SOCKS5 server with very moderate resource usage"
  homepage "https://github.com/rofl0r/microsocks"
  url "https://github.com/rofl0r/microsocks/archive/refs/tags/v1.0.5.tar.gz"
  sha256 "939d1851a18a4c03f3cc5c92ff7a50eaf045da7814764b4cb9e26921db15abc8"
  license "MIT"
  head "https://github.com/rofl0r/microsocks.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "be14c07ec85305896226cb190d069c99dfdd25dfb2a77ba02da93ab82a2c4fba"
  end

  if OS.ohos?
    # OHOS: musl libc needs a larger stack for getaddrinfo() during the SOCKS
    # handshake; the generic 16 KiB thread stack overflows and crashes.
    patch do
      file "Patches/microsocks/0001-ohos-thread-stack.patch"
    end
  end

  def install
    system "make", "install", "prefix=#{prefix}"
  end

  test do
    port = free_port
    spawn bin/"microsocks", "-p", port.to_s
    sleep 2
    output = shell_output("curl --socks5 0.0.0.0:#{port} https://brew.sh")
    assert_match "The Package Manager for Everywhere", output
  end
end
