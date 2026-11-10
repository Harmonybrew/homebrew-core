class BasisUniversal < Formula
  desc "Basis Universal GPU texture codec command-line compression tool"
  homepage "https://github.com/BinomialLLC/basis_universal"
  url "https://github.com/BinomialLLC/basis_universal/archive/refs/tags/v2_50.tar.gz"
  sha256 "216e49e1f4213d4bfa4afaa07527e16bac28533dddd444197d3aa19230ac130c"
  license "Apache-2.0"
  revision 1
  head "https://github.com/BinomialLLC/basis_universal.git", branch: "master"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:[._]\d+)+)$/i)
    strategy :git do |tags, regex|
      tags.filter_map { |tag| tag[regex, 1]&.tr("_", ".") }
    end
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "cc3be8d8b76bb7822d16765eb5929b7ed059abd1d570b34ae163caa8cd72cbf5"
  end

  depends_on "cmake" => :build
  # muslext supplies qsort_r(3), which musl libc does not export.
  depends_on "muslext" if OS.ohos?

  deny_network_access!

  def install
    args = []
    if OS.ohos?
      # The bundled zstd dictionary builder calls qsort_r; CMake does not
      # propagate CFLAGS from the environment to its compile commands.
      ENV.append "CFLAGS", "-include muslext/qsort_r.h"
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      args = [
        "-DCMAKE_C_FLAGS=#{ENV["CFLAGS"]}",
        "-DCMAKE_EXE_LINKER_FLAGS=#{ENV["LDFLAGS"]}",
      ]
    end

    system "cmake", "-S", ".", "-B", "build", *std_cmake_args, *args
    system "cmake", "--build", "build"
    bin.install "bin/basisu"
  end

  test do
    system bin/"basisu", test_fixtures("test.png")
    assert_path_exists testpath/"test.ktx2"
  end
end
