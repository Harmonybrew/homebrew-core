class Kalign < Formula
  desc "Fast multiple sequence alignment program for biological sequences"
  homepage "https://github.com/TimoLassmann/kalign"
  url "https://github.com/TimoLassmann/kalign/archive/refs/tags/v4.0.1.tar.gz"
  sha256 "336703918b3ccb20d976940aca302887604e97b5dcfaf1bf0fbef80cc33be671"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8ed9969a9c4263241aed45353037147f34d37c658ea7916069118fad6f0e071a"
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
