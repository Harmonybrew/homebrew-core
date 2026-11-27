class UnameIsLinux < Formula
  desc "Make uname report Linux on Linux-compatible kernels"
  homepage "https://github.com/hqzing/uname-is-linux"
  url "https://github.com/hqzing/uname-is-linux/archive/refs/tags/v1.0.0.tar.gz"
  sha256 "c4f1334243e91e54d49f2f5a41a743e5c01fca5f931577337fde2b7fda9e4ed3"
  license "0BSD"
  revision 2

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a8b7534f4eded8acca5825b60f0f58e3de337d6f45a1d10e86b4127381f0872e"
  end

  keg_only "it is a library for explicit LD_PRELOAD injection and should not be linked globally"

  def install
    system ENV.cc, "-fPIC", "-shared", "uname.c", "-o", "libuname.so"
    lib.install "libuname.so"
  end

  test do
    nodename = shell_output("uname -n").strip
    version = shell_output("uname -v").strip
    machine = shell_output("uname -m").strip

    with_env(LD_PRELOAD: lib/"libuname.so") do
      assert_equal "Linux", shell_output("uname -s").strip
      assert_equal "6.6.89", shell_output("uname -r").strip
      assert_equal nodename, shell_output("uname -n").strip
      assert_equal version, shell_output("uname -v").strip
      assert_equal machine, shell_output("uname -m").strip
    end
  end
end
