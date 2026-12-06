class Qpdf < Formula
  desc "Tools for and transforming and inspecting PDF files"
  homepage "https://qpdf.sourceforge.io/"
  url "https://github.com/qpdf/qpdf/releases/download/v12.4.3/qpdf-12.4.3.tar.gz"
  sha256 "c65364f01a47bdbbe3347288fcb47974138192b780827ef815fc677429733563"
  license "Apache-2.0"
  compatibility_version 1

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "48765e7c161708f1024d583b533a1d5bf77da4810ac8c0c0e4fccee8144d8df4"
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
