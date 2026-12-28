class Qpdf < Formula
  desc "Tools for and transforming and inspecting PDF files"
  homepage "https://qpdf.sourceforge.io/"
  url "https://github.com/qpdf/qpdf/releases/download/v12.4.4/qpdf-12.4.4.tar.gz"
  sha256 "a01a144904e591f075ffb9e9e559efb52996279badd88ac46d662d3bbc5e36ef"
  license "Apache-2.0"
  compatibility_version 1

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1bc60e1128f17ef5fab5d0737ba977045aad93d8c00441387cc1bde976a1761c"
  end

  depends_on "cmake" => :build
  depends_on "jpeg-turbo"
  depends_on "openssl@4"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  deny_network_access!

  if OS.ohos?
    # OpenHarmony's libc++ 15 marks the <ranges> algorithms as incomplete unless
    # the experimental library is enabled, so `std::ranges::find_if_not` is not
    # declared there. Use the C++11 iterator algorithm instead.
    patch do
      file "Patches/qpdf/0001-ohos-libcxx-ranges-find-if-not.patch"
    end
  end

  def install
    system "cmake", "-S", ".", "-B", "build",
                    "-DUSE_IMPLICIT_CRYPTO=0",
                    "-DREQUIRE_CRYPTO_OPENSSL=1",
                    "-DCMAKE_INSTALL_RPATH=#{rpath}",
                    *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    system bin/"qpdf", "--version"
  end
end
