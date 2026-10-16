class Spoa < Formula
  desc "SIMD partial order alignment tool/library"
  homepage "https://github.com/rvaser/spoa"
  url "https://github.com/rvaser/spoa/archive/refs/tags/4.1.6.tar.gz"
  sha256 "5c69a2329456f9d7f611eccddf5cc8e85414a2f2ad23b539f77140919ba0da27"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "19c6cb60feb3f17c67e6dc303792487c420ae27ec3ac27a0be5704ebc40c5059"
  end

  depends_on "cmake" => :build

  on_linux do
    # HarmonyOS keeps `zlib`; upstream now uses `zlib-ng-compat` on Linux.
    uses_from_macos "zlib" if OS.ohos?
    depends_on "zlib-ng-compat" unless OS.ohos?
  end

  def install
    args = %w[
      -DBUILD_SHARED_LIBS=ON
      -Dspoa_build_tests=OFF
    ]
    args << "-DCMAKE_INSTALL_RPATH=#{rpath}" if OS.mac?
    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
    pkgshare.install "test/data"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/spoa --version")

    output = shell_output("#{bin}/spoa #{pkgshare}/data/sample.fastq.gz")
    assert_match ">Consensus", output
  end
end
