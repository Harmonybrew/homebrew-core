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
  revision 1
  head "https://github.com/MaskRay/ccls.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3c2a0cc8a4540f5ab54eebebf70f2fe708bab51fe4090aabe900237c61b66184"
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
      # llvm provides the target libc++_shared.so; keep a private copy so the
      # installed ccls does not depend on the build-only llvm runtime.
      libcxx_runtime = libexec
      libcxx_runtime.mkpath
      libcxx_shared = llvm.opt_prefix/"lib/aarch64-linux-ohos/libc++_shared.so"
      odie "llvm is missing libc++_shared.so" unless libcxx_shared.exist?
      cp libcxx_shared, libcxx_runtime/"libc++_shared.so"
      ENV.append "LDFLAGS",
                 "-nostdlib++ -L#{libcxx_runtime} -Wl,-rpath,#{libcxx_runtime} " \
                 "-Wl,--no-as-needed -lc++_shared"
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
