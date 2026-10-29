class Teamtype < Formula
  desc "Peer-to-peer, editor-agnostic collaborative editing of local text files"
  homepage "https://teamtype.github.io/teamtype/"
  url "https://github.com/teamtype/teamtype/archive/refs/tags/v0.9.3.tar.gz"
  sha256 "c018dcd454645a01b8a0db5996b4f402471bc5c6ee2ad19091b9e30bbee993c7"
  license "AGPL-3.0-or-later"
  head "https://github.com/teamtype/teamtype.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a439b773e1b1794b35224c5b3cc4a941487c131e9af006830f1b3f58d6653bbc"
  end

  depends_on "rust" => :build

  on_linux do
    depends_on "zlib-ng-compat"
  end

  def install
    system "cargo", "install", *std_cargo_args(path: "crates/teamtype")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/teamtype --version")

    (testpath/".teamtype").mkpath
    expected = "For security reasons, the parent directory of the socket must only be accessible by the current user"
    assert_match expected, pipe_output("#{bin}/teamtype share 2>&1", "y", 1)
  end
end
