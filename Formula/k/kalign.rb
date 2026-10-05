class Kalign < Formula
  desc "Fast multiple sequence alignment program for biological sequences"
  homepage "https://github.com/TimoLassmann/kalign"
  url "https://github.com/TimoLassmann/kalign/archive/refs/tags/v3.6.0.tar.gz"
  sha256 "4af0af2764509c3e83d501c6d8260b8c69bd8fd02456ed41c18583a23f4781d7"
  license "Apache-2.0"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7cf07a2ab7a52a8db52d5fd322a2072e8f2d3c66fcb5e8595d3f13f8722c4b48"
  end

  depends_on "cmake" => :build

  on_macos do
    depends_on "libomp"
  end

  # Harmonybrew: OHOS builds, like macOS, link against libomp for OpenMP.
  # Upstream now declares it only inside `on_macos`; keep the OHOS dependency
  # set unchanged so the existing arm64_ohos bottle builds as before.
  depends_on "libomp" if OS.ohos?

  deny_network_access!

  def install
    args = %w[
      -DENABLE_AVX=OFF
      -DENABLE_AVX2=OFF
    ]

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    input = ">1\nA\n>2\nA"
    (testpath/"test.fa").write(input)
    output = shell_output("#{bin}/kalign test.fa")
    assert_match input, output
  end
end
