class Libftdi < Formula
  desc "Library to talk to FTDI chips"
  homepage "https://www.intra2net.com/en/developer/libftdi"
  url "https://www.intra2net.com/en/developer/libftdi/download/libftdi1-1.5.tar.bz2"
  sha256 "7c7091e9c86196148bd41177b4590dccb1510bfe6cea5bf7407ff194482eb049"
  license "LGPL-2.1-only"
  compatibility_version 1

  livecheck do
    url "https://www.intra2net.com/en/developer/libftdi/download.php"
    regex(/href=.*?libftdi1[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "096875771a355a94c5430e276c5a3448e742322c43421a05bb89bbe1b3caa8d9"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "swig" => :build
  depends_on "boost" => :no_linkage
  depends_on "confuse"
  depends_on "libusb"

  # Patch to fix pkg-config flags issue. Homebrew/homebrew-core#71623
  # http://developer.intra2net.com/git/?p=libftdi;a=commit;h=cdb28383402d248dbc6062f4391b038375c52385
  # Backport commits to increase to cmake 3.5 minimum needed by cmake 4
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/982ad54cbe05e716249a9da25463b20f816d0231/Patches/libftdi/1.5.patch"
    sha256 "0533956c5fb6785a6ec93431bc70982544ba46ae0dd69fcc51f1857c49f9f123"
  end

  def install
    if OS.ohos?
      # OHOS: libftdi guesses LIB_SUFFIX=64 on Linux and ignores
      # CMAKE_INSTALL_LIBDIR, so install into Homebrew's standard `lib`.
      system "cmake", "-S", ".", "-B", "build",
                      "-DCMAKE_BUILD_WITH_INSTALL_RPATH=ON",
                      "-DCMAKE_CXX_STANDARD=11",
                      "-DCMAKE_INSTALL_RPATH=#{rpath};#{rpath(source: pkgshare/"examples/bin")}",
                      "-DFTDIPP=ON",
                      "-DPYTHON_BINDINGS=OFF",
                      "-DLIB_SUFFIX=",
                      *std_cmake_args
    else
      system "cmake", "-S", ".", "-B", "build",
                      "-DCMAKE_BUILD_WITH_INSTALL_RPATH=ON",
                      "-DCMAKE_CXX_STANDARD=11",
                      "-DCMAKE_INSTALL_RPATH=#{rpath};#{rpath(source: pkgshare/"examples/bin")}",
                      "-DFTDIPP=ON",
                      "-DPYTHON_BINDINGS=OFF",
                      *std_cmake_args
    end
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    pkgshare.install "examples"
    (pkgshare/"examples/bin").install buildpath.glob("build/examples/*").select { |f| f.file? && f.executable? }
  end

  test do
    system pkgshare/"examples/bin/find_all"
  end
end
