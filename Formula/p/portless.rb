class Portless < Formula
  desc "Replace port numbers with stable, named local URLs for humans and agents"
  homepage "https://portless.sh"
  url "https://registry.npmjs.org/portless/-/portless-0.19.0.tgz"
  sha256 "3740c752ce660fd685b13f5e38bccd0439b3ee9041d2b5de5ff1a0573e4ad3a8"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4973307d14879d00ff7c96cd69d4565cb9a3e154cb74805e397ce69db5400de1"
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
