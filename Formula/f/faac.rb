class Faac < Formula
  desc "ISO AAC audio encoder"
  homepage "https://freewareadvancedaudio.github.io"
  url "https://github.com/FreewareAdvancedAudio/faac/archive/refs/tags/faac-3.1.2.tar.gz"
  sha256 "104049c62240d09cf1c98ebf842488dc2cecfccd510aaba36f7ef4cc0d39e6d9"
  license "LGPL-2.1-or-later"
  compatibility_version 3
  head "https://github.com/FreewareAdvancedAudio/faac.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f1ac67ea9569e00c1d1b794f4f85ce682ff4fe17b112540b8ea8e8f1015566fb"
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build

  def install
    system "meson", "setup", "build", *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    system bin/"faac", test_fixtures("test.mp3"), "-P", "-o", "test.m4a"
    assert_path_exists testpath/"test.m4a"
  end
end
