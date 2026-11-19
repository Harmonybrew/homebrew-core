class Portless < Formula
  desc "Replace port numbers with stable, named local URLs for humans and agents"
  homepage "https://portless.sh"
  url "https://registry.npmjs.org/portless/-/portless-0.18.1.tgz"
  sha256 "f362d68270a847e8193be946c26c44eff0f2649e33c2cfe60af135f711e04ca9"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ba303a6f03931d40f97e09914767e8a44c94ae36de22e5c11c9898aebd7dd3ec"
  end

  if OS.ohos?
    # OHOS procps lacks the BSD-style `ps` flags used to enumerate process
    # trees and to read process start times; use POSIX `ps` and /proc instead.
    patch do
      file "Patches/portless/0001-ohos-process-helpers.patch"
    end
  end

  depends_on "node"

  deny_network_access!

  def install
    if OS.ohos?
      # The published package only lists darwin/linux/win32 in its "os" field,
      # so npm rejects this pure-JavaScript package with EBADPLATFORM on OHOS.
      inreplace "package.json", /"os": \[\s*"darwin",\s*"linux",\s*"win32"\s*\]/,
                '"os": ["darwin", "linux", "win32", "openharmony"]'
    end

    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    ENV["PORTLESS_STATE_DIR"] = (testpath/".portless").to_s
    ENV["PORTLESS_PORT"] = "1355"
    ENV["PORTLESS_HTTPS"] = "0"

    assert_match "myapp.localhost -> 127.0.0.1:4795", shell_output("#{bin}/portless alias myapp 4795")
    assert_equal "http://myapp.localhost:1355", shell_output("#{bin}/portless get myapp").chomp
  end
end
