class Connect < Formula
  desc "Provides SOCKS and HTTPS proxy support to SSH"
  homepage "https://github.com/gotoh/ssh-connect"
  url "https://github.com/gotoh/ssh-connect/archive/refs/tags/1.106.tar.gz"
  sha256 "4f07eec36e6da2c4641a9ea9a2fd0617d6fc6aff5b65b6433f8a6447bea8a002"
  license "GPL-2.0-or-later"
  head "https://github.com/gotoh/ssh-connect.git", branch: "master"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d2107f75f1d3cc20d06e1ec853b1628825997747691794c99124d7cb4c4468a6"
  end

  if OS.ohos?
    # OHOS's musl libc does not export the global resolver state (_res), so
    # reject the -R <nameserver> option instead of failing to compile.
    patch do
      file "Patches/connect/0001-ohos-resolver-no-_res.patch"
    end
  end

  def install
    system "make"
    bin.install "connect"
  end

  test do
    system bin/"connect"
  end
end
