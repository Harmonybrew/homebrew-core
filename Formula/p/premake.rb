class Premake < Formula
  desc "Write once, build anywhere Lua-based build system"
  homepage "https://premake.github.io/"
  url "https://github.com/premake/premake-core/archive/refs/tags/v5.0.0.tar.gz"
  sha256 "ed52d17463112d6b93bc6e34bb6e15c6332e1f313ad5259fdde60e270aa30aec"
  license "BSD-3-Clause"
  version_scheme 1
  head "https://github.com/premake/premake-core.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "80d8739788ce77672e1ad685bef5725284a771d27459853d3302bbecd91ebb42"
  end

  on_linux do
    depends_on "util-linux" # for uuid
  end

  if OS.ohos?
    # OpenHarmony's musl libc does not provide getpass(3), which the POSIX
    # branch of os_getpass.c relies on. The patch adds a termios fallback.
    patch do
      file "Patches/premake/0001-ohos-getpass.patch"
    end
  end

  def install
    platform = OS.mac? ? "osx" : "linux"
    system "make", "-f", "Bootstrap.mak", platform
    system "./bin/release/premake5", "gmake"
    system "./bin/release/premake5", "embed"
    system "make"
    bin.install "bin/release/premake5"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/premake5 --version")
  end
end
