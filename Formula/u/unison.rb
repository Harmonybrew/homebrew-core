class Unison < Formula
  desc "File synchronization tool"
  homepage "https://www.cis.upenn.edu/~bcpierce/unison/"
  url "https://github.com/bcpierce00/unison/archive/refs/tags/v2.54.0.tar.gz"
  sha256 "0f14154611a2dfebb8c229be85ceda29a750eace4fb75d06e0d43fe5b58a6e87"
  license "GPL-3.0-or-later"
  head "https://github.com/bcpierce00/unison.git", branch: "master"

  # The "latest" release on GitHub sometimes points to unstable versions (e.g.,
  # release candidates), so we check the Git tags instead.
  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ddec356669911141650fed54305024510614050d36cf0483d7e36fab35146b5d"
  end

  depends_on "ocaml" => :build

  def install
    system "make"
    system "make", "install", "prefix=#{prefix}"
    bin.install "src/unison"
    bin.install "src/unison-fsmonitor" if OS.linux?
    man1.install "man/unison.1"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/unison -version")
  end
end
