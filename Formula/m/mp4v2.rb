class Mp4v2 < Formula
  desc "Read, create, and modify MP4 files"
  homepage "https://mp4v2.org"
  url "https://github.com/enzo1982/mp4v2/releases/download/v2.1.4/mp4v2-2.1.4.tar.bz2"
  sha256 "f4c74e7f3118122e989c6b1f2f34811f6bec86a578a6471428a78b2fb40ed877"
  license "MPL-1.1"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "36d7cc9dbbe0819cce2172a11b9b403240a23e13a4e383c4dfec7ad107608871"
  end

  depends_on "pkgconf" => :build

  conflicts_with "bento4", because: "both install `mp4extract` and `mp4info` binaries"

  deny_network_access!

  def install
    system "./configure", *std_configure_args
    system "make"
    system "make", "install"
    system "make", "install-man"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/mp4art --version")
  end
end
