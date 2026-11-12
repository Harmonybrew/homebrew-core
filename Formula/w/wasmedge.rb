class Wasmedge < Formula
  desc "Lightweight, high-performance, and extensible WebAssembly runtime"
  homepage "https://WasmEdge.org/"
  url "https://github.com/WasmEdge/WasmEdge/releases/download/0.18.1/WasmEdge-0.18.1-src.tar.gz"
  sha256 "589031c828628fbae8576e9d6ef497ac9888bca964dacacaa79ad9c82f9538bc"
  license "Apache-2.0"
  head "https://github.com/WasmEdge/WasmEdge.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1aac542ba36e81be3725c2e712e43a7ae6c3f01b1f71252af2214cf167b6e5e9"
  end

  depends_on "cmake" => :build
  depends_on "fmt"
  depends_on "lld"
  depends_on "llvm"
  depends_on "spdlog"

  # fmt 12.2 dropped operator~ on uint128_fallback; upstream fix not in 0.17.1.

  if OS.ohos?
    # OHOS musl does not provide glibc's __GLIBC_PREREQ or macOS' O_SYMLINK,
    # so select the Linux timerfd/utimensat paths that musl implements.
    patch do
      file "Patches/wasmedge/0001-ohos-musl-linux-apis.patch"
    end
  end

  deny_network_access!

  def install
    # Use CMAKE_BUILD_WITH_INSTALL_RPATH to keep versioned LLVM in RPATH on Linux
    args = ["-DCMAKE_BUILD_WITH_INSTALL_RPATH=ON"] if OS.linux?

    if OS.ohos?
      # The OHOS SDK ships an LLVM CMake package without the static libraries
      # WasmEdge needs, and its ThinLTO backend crashes on WasmEdge. Use the
      # Homebrew LLVM/LLD packages and disable LTO on OHOS.
      args += [
        "-DLLVM_DIR=#{formula_opt_lib("llvm")}/cmake/llvm",
        "-DLLD_DIR=#{formula_opt_lib("lld")}/cmake/lld",
        "-DWASMEDGE_FORCE_DISABLE_LTO=ON",
      ]
    end

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    # sum.wasm was taken from wasmer.rb
    wasm = ["0061736d0100000001070160027f7f017f030201000707010373756d00000a09010700200020016a0b"].pack("H*")
    (testpath/"sum.wasm").write(wasm)
    assert_equal "3\n",
      shell_output("#{bin}/wasmedge --reactor #{testpath/"sum.wasm"} sum 1 2")
  end
end
