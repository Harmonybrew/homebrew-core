class Bkcrack < Formula
  desc "Crack legacy zip encryption with Biham and Kocher's known plaintext attack"
  homepage "https://github.com/kimci86/bkcrack"
  url "https://github.com/kimci86/bkcrack/archive/refs/tags/v1.8.2.tar.gz"
  sha256 "1fc10f3795c5728172d2a9e5b1a77d6b109e7160ec57210951325d0433a6878f"
  license "Zlib"
  head "https://github.com/kimci86/bkcrack.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f0c56ed12f4d49c10b1cb6d44bcf6e4a6bfaf056888f5cfb6fcf5536e90cfa18"
  end

  depends_on "cmake" => :build

  deny_network_access!

  def install
    # OHOS libc++ 15 hides the C++20 ranges algorithms behind this switch.
    ENV.append "CXXFLAGS", "-D_LIBCPP_ENABLE_EXPERIMENTAL" if OS.ohos?

    system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    system "cmake", "--build", "build"
    bin.install "build/src/cli/bkcrack"
    pkgshare.install "example"
  end

  test do
    output = shell_output("#{bin}/bkcrack -L #{pkgshare}/example/secrets.zip")
    assert_match "advice.jpg", output
    assert_match "spiral.svg", output

    assert_match version.to_s, shell_output("#{bin}/bkcrack --help")
  end
end
