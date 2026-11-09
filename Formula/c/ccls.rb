class Ccls < Formula
  desc "C/C++/ObjC language server"
  homepage "https://github.com/MaskRay/ccls"
  # NOTE: Upstream often does not mark the latest release on GitHub, so
  #       this can be updated with the new tag.
  #       https://github.com/Homebrew/homebrew-core/pull/106939
  #       https://github.com/MaskRay/ccls/issues/786
  #       https://github.com/MaskRay/ccls/issues/895
  url "https://github.com/MaskRay/ccls/archive/refs/tags/0.20261004.tar.gz"
  sha256 "8e022718ac8d54aef36cd728a177ad036994d7abf535941b948ae14d1a9085dd"
  license "Apache-2.0"
  head "https://github.com/MaskRay/ccls.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6c1e7b176991c36d4aac180c088cae20b7c178266016aaf2791155ea65f96163"
  end

  depends_on "cmake" => :build
  depends_on "lld" => :build if OS.ohos?
  depends_on "rapidjson" => :build
  depends_on "llvm"

  def llvm
    deps.reject { |d| d.build? || d.test? }
        .find { |f| f.name.match?(/^llvm(@\d+)?$/) }
        .to_formula
  end

  deny_network_access!

  def install
    ENV.append "LDFLAGS", "-Wl,-rpath,#{rpath(target: llvm.opt_lib)}" if OS.linux?
    if OS.ohos?
      # OHOS clang links the static libc++ archive by default, while llvm's
      # shared libraries use libc++_shared.so. Build a private runtime from the
      # llvm formula's libc++ so ccls and llvm share a single libc++.
      libcxx_static = llvm.opt_prefix/"lib/aarch64-linux-ohos"
      libcxx_runtime = libexec
      libcxx_runtime.mkpath
      system llvm.opt_bin/"clang++",
             "-shared", "-fPIC", "-fuse-ld=lld", "-nostdlib++",
             "-Wl,--whole-archive",
             libcxx_static/"libc++_static.a", libcxx_static/"libunwind.a",
             "-Wl,--no-whole-archive", "-lc",
             "-Wl,-soname,libc++_shared.so",
             "-o", libcxx_runtime/"libc++_shared.so"
      ENV.append "LDFLAGS", "#{libcxx_runtime}/libc++_shared.so -Wl,-rpath,#{libcxx_runtime}"
    end
    resource_dir = Utils.safe_popen_read(llvm.opt_bin/"clang", "-print-resource-dir").chomp
    resource_dir.gsub! llvm.prefix.realpath, llvm.opt_prefix
    system "cmake", "-S", ".", "-B", "build", "-DCLANG_RESOURCE_DIR=#{resource_dir}", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    output = shell_output("#{bin}/ccls -index=#{testpath} 2>&1")

    resource_dir = output.match(/resource-dir=(\S+)/)[1]
    assert_path_exists "#{resource_dir}/include"
  end
end
