class CmakeDocs < Formula
  desc "Documentation for CMake"
  homepage "https://www.cmake.org/"
  url "https://github.com/Kitware/CMake/releases/download/v4.5.2/cmake-4.5.2.tar.gz"
  mirror "http://fresh-center.net/linux/misc/cmake-4.5.2.tar.gz"
  mirror "http://fresh-center.net/linux/misc/legacy/cmake-4.5.2.tar.gz"
  sha256 "643d30d1e939eaf827a9a8c4f1ec3ff67c2f6df9f8b90dc523f2c37eb545a2a7"
  license "BSD-3-Clause"
  head "https://gitlab.kitware.com/cmake/cmake.git", branch: "master"

  livecheck do
    formula "cmake"
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "50bf12427c13ab53967170a78a33364ff7a6fb40831307ff2f1c40f9e3031a62"
  end

  depends_on "cmake" => :build
  depends_on "sphinx-doc" => :build

  deny_network_access!

  def install
    args = %w[
      -DCMAKE_DOC_DIR=share/doc/cmake
      -DCMAKE_MAN_DIR=share/man
      -DSPHINX_MAN=ON
      -DSPHINX_HTML=ON
    ]
    system "cmake", "-S", "Utilities/Sphinx", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    assert_path_exists share/"doc/cmake/html"
    assert_path_exists man
  end
end
