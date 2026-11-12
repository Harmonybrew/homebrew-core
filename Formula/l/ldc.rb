class Ldc < Formula
  desc "Portable D programming language compiler"
  homepage "https://wiki.dlang.org/LDC"
  url "https://github.com/ldc-developers/ldc/releases/download/v1.43.0/ldc-1.43.0-src.tar.gz"
  sha256 "d655aad0daf0ce9a17b2ffffb947bb79ec6968bc7fb88bc918316dbe78c616e7"
  license "BSD-3-Clause"
  head "https://github.com/ldc-developers/ldc.git", branch: "master"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "723f38306d64b16f46eff2500a20fc8b22ec72693d1b00c07d5cebbec0a18d8f"
  end

  depends_on "cmake" => :build
  depends_on "muslext" => :build if OS.ohos?
  depends_on "ohos-sdk-native" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "lld" => :test
  depends_on "llvm"

  resource "ldc-bootstrap" do
    on_macos do
      on_arm do
        url "https://github.com/ldc-developers/ldc/releases/download/v1.42.0/ldc2-1.42.0-osx-arm64.tar.xz"
        sha256 "7a68e21c5305766a74f4736cc891a7942db7842a9226623209504bc85c701382"
      end
      on_intel do
        url "https://github.com/ldc-developers/ldc/releases/download/v1.42.0/ldc2-1.42.0-osx-x86_64.tar.xz"
        sha256 "3d3d4283c2f0856f65aca4af3c1e14d25f12619808893ca755ea6f088508503e"
      end
    end
    on_linux do
      on_arm do
        if OS.ohos?
          # OHOS uses musl libc, so the glibc-based Linux bootstrap cannot run.
          # Use upstream's official static Alpine/musl build of the same version.
          url "https://github.com/ldc-developers/ldc/releases/download/v1.42.0/ldc2-1.42.0-alpine-aarch64.tar.xz"
          sha256 "5194dd0b1be75a13cb382736717a945f4bc8d42ae94faf8bd50fbc94d4bd32f7"
        else
          url "https://github.com/ldc-developers/ldc/releases/download/v1.42.0/ldc2-1.42.0-linux-aarch64.tar.xz"
          sha256 "687707c3e20ff910528eb2d92f27a98cb0960284de3b026e6bf20284ac1c8511"
        end
      end
      on_intel do
        url "https://github.com/ldc-developers/ldc/releases/download/v1.42.0/ldc2-1.42.0-linux-x86_64.tar.xz"
        sha256 "a7bc9c956138f558cadf9c962352f59d41c80df6eb3ae3f8039f25be14a69303"
      end
    end
  end

  if OS.ohos?
    # OHOS' musl does not provide the pthread cancellation API used by the
    # prebuilt bootstrap runtime, and SIGRTMIN (35) cannot be delivered to
    # druntime's GC suspension handler. Both issues are fixed for OHOS only.
    patch do
      file "Patches/ldc/0001-ohos-thread-gc-signals.patch"
    end
    patch do
      file "Patches/ldc/0002-ohos-bootstrap-pthread-shim.patch"
    end
  end

  def llvm
    deps.reject { |d| d.build? || d.test? }
        .map(&:to_formula)
        .find { |f| f.name.match?(/^llvm(@\d+)?$/) }
  end

  def install
    (buildpath/"ldc-bootstrap").install resource("ldc-bootstrap")

    args = %W[
      -DCMAKE_INSTALL_RPATH=#{rpath}
      -DD_COMPILER=#{buildpath}/ldc-bootstrap/bin/ldmd2
      -DINCLUDE_INSTALL_DIR=#{include}/dlang/ldc
      -DLLVM_ROOT_DIR=#{llvm.opt_prefix}
      -DCOMPILER_RT_BASE_DIR=#{llvm.opt_lib}/clang
    ]

    if OS.ohos?
      # Compile against OHOS' libc++ 15 headers instead of LLVM's bundled
      # libc++ 23 headers. The system runtime is libc++ 15, and the newer
      # headers reference symbols (e.g. std::__n1::__hash_memory) that it
      # does not provide. LDC only requires C++17, which libc++ 15 supports.
      sdk_libcxx = formula_opt_prefix("ohos-sdk-native")/"llvm/include/libcxx-ohos/include/c++/v1"
      ENV.append "CXXFLAGS", "-nostdinc++ -isystem #{sdk_libcxx}"

      # The prebuilt bootstrap's druntime references pthread cancellation
      # symbols that OHOS' musl does not export. Link a no-op shim into the
      # bootstrap's configure probes and build tools; it is not installed.
      shim_source = buildpath/"runtime/ohos-bootstrap-pthread-shim.c"
      shim_object = buildpath/"ohos-bootstrap-pthread-shim.o"
      shim_library = buildpath/"libohos-bootstrap-pthread-shim.a"
      system ENV.cc, "-c", "-fPIC", "-o", shim_object, shim_source
      system "ar", "rcs", shim_library, shim_object
      # Only pthread cancellation is shimmed. program_invocation_* come from
      # the static muslext archive below; both are linked solely into the
      # bootstrap's linker probes and never enter the installed bottle.
      muslext_static = formula_opt_lib("muslext")/"libmuslext.a"
      args << "-DD_COMPILER_FLAGS=-O -release -L#{shim_library} -L#{muslext_static}"

      # The OHOS sysroot only provides static libc++ archives, but Homebrew's
      # libLLVM is a shared library that runs against the system's
      # libc++_shared.so. Linking both copies into one process breaks RTTI
      # (e.g. gen_gccbuiltins dies with std::bad_cast), so link all C++
      # executables against the same shared libc++ as libLLVM.
      args << "-DCMAKE_EXE_LINKER_FLAGS=-nostdlib++ -Wl,--no-as-needed /lib64/libc++_shared.so"
    end

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.d").write <<~D
      import std.stdio;
      void main() {
        writeln("Hello, world!");
      }
    D
    system bin/"ldc2", "test.d"
    assert_match "Hello, world!", shell_output("./test")
    lld = deps.map(&:to_formula).find { |f| f.name.match?(/^lld(@\d+(\.\d+)*)?$/) }
    with_env(PATH: "#{lld.opt_bin}:#{ENV["PATH"]}") do
      system bin/"ldc2", "-flto=thin", "--linker=lld", "test.d"
      assert_match "Hello, world!", shell_output("./test")
      system bin/"ldc2", "-flto=full", "--linker=lld", "test.d"
      assert_match "Hello, world!", shell_output("./test")
    end
    system bin/"ldmd2", "test.d"
    assert_match "Hello, world!", shell_output("./test")
  end
end
