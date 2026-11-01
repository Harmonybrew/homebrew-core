class Glyr < Formula
  desc "Music related metadata search engine with command-line interface and C API"
  homepage "https://github.com/sahib/glyr"
  url "https://github.com/sahib/glyr/archive/refs/tags/1.0.10.tar.gz"
  sha256 "77e8da60221c8d27612e4a36482069f26f8ed74a1b2768ebc373c8144ca806e8"
  license "LGPL-3.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d1d2af0390d4a5645e9924931233792dc7f48ae2489ca933fd70594c4ef61e93"
  end

  # Various lyrics providers broken, https://github.com/sahib/glyr/issues/102
  deprecate! date: "2025-12-08", because: :unmaintained
  disable! date: "2026-12-08", because: :unmaintained

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "gettext"
  depends_on "glib"

  uses_from_macos "curl"
  uses_from_macos "sqlite"

  # Fix build with curl
  patch do
    url "https://salsa.debian.org/multimedia-team/glyr/-/raw/5425c57b7d5716b91553fdf65ec117eda45ae025/debian/patches/0003-Import-curl.h-instead-of-a-header-subset.patch"
    sha256 "c97a4a96c30219f5c31b21501a8e37cff18817d02451634654a949a0ec8303a3"
    type :unofficial
    resolves "https://bugs.debian.org/1114127"
  end

  def install
    args = %W[-DCMAKE_INSTALL_RPATH=#{rpath}]
    # Workaround to build with CMake 4
    args << "-DCMAKE_POLICY_VERSION_MINIMUM=3.5"
    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    # The online lyrics providers are gone, so look up a local biography instead
    song = testpath/"Beatles/Help/song.mp3"
    song.dirname.mkpath
    touch song
    (testpath/"Beatles/BIOGRAPHY.txt").write "The Beatles were an English rock band."

    args = %W[artistbio --from musictree --artist Beatles --musictree-path #{song} -w stdout]
    output = shell_output("#{bin}/glyrc #{args.join(" ")}")
    assert_match "The Beatles were an English rock band.", output
  end
end
