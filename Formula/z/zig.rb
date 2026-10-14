class Zig < Formula
  desc "Programming language designed for robustness, optimality, and clarity"
  homepage "https://ziglang.org/"
  url "https://ziglang.org/download/0.17.0/zig-0.17.0.tar.xz"
  sha256 "b6c7f1728f043700d6529bac980800792f824256a9d2f1839b3d62beed0b8abd"
  license "MIT"
  compatibility_version 1

  livecheck do
    url "https://ziglang.org/download/"
    regex(/href=.*?zig[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a7a13a82e0ea55de281db5b033e87bae1acfb65234db96784fad9f93de4f1df7"
  end

  depends_on "cmake" => :build
  depends_on "lld@22"
  depends_on "llvm@22"

  # NOTE: `z3` should be macOS-only dependency whenever we need to re-add
  on_macos do
    depends_on "zstd"
  end

  on_linux do
    # The sysroot (libc headers, `libc.a`/`libc.so`, `crt*.o`) and the clang
    # resource directory (`clang_rt.crtbegin.o`, `libc++.so`) a native
    # `aarch64-linux-ohos` build links against.
    depends_on "ohos-sdk-native" => :build if OS.ohos?
  end

  # https://github.com/Homebrew/homebrew-core/issues/209483
  skip_clean "lib/zig/libc/darwin/libSystem.tbd"

  # Force Zig to use the system libc++ on Darwin. Without this, the vendored
  # libc++ gives `zig` a private std::error_code category that disagrees with
  # libLLVM.dylib's, breaking comparisons across the boundary — e.g. `zig ar`
  # can't create new archives with ZIG_SHARED_LLVM=ON.
  # https://github.com/Homebrew/homebrew-core/issues/278849
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/6f604139f2a4351339fc87ced914cdf17a7e8134/Patches/zig/0.16.patch"
    sha256 "c07ea04c222248335cbcf8a676ec6339afcd7070ed313a1ba12499bba21e2c25"
    type :unofficial
  end

  if OS.ohos?
    # OpenHarmony host support; the patch carries the `OpenHarmony:` notes.
    patch do
      file "Patches/zig/0001-ohos-host-support.patch"
    end
  end

  deny_network_access!

  def install
    # Reduce max_rss to build on CI with less than 8GB memory available
    inreplace "build.zig", ".max_rss = 8_000_000_000,", ".max_rss = 6_900_000_000,"
    if OS.ohos?
      # `max_rss` only fails a compile step whose peak exceeds the declared
      # bound, but the build runner also refuses a bound larger than the
      # builders have, so keep this within the OpenHarmony builders' memory.
      inreplace "build.zig", ".max_rss = 6_900_000_000,", ".max_rss = 16_000_000_000,"
    end

    llvm = deps.find { |dep| dep.name.match?(/^llvm(@\d+)?$/) }
               .to_formula
    if llvm.versioned_formula? && deps.any? { |dep| dep.name == "z3" }
      # Don't remove this check even if we're using a versioned LLVM
      # to avoid accidentally keeping it when not needed in the future.
      odie "`z3` dependency should be removed!"
    end

    # Workaround for https://github.com/Homebrew/homebrew-core/pull/141453#discussion_r1320821081.
    # This will likely be fixed upstream by https://github.com/ziglang/zig/pull/16062.
    if OS.linux?
      ENV["NIX_LDFLAGS"] = ENV["HOMEBREW_RPATH_PATHS"].split(":")
                                                      .map { |p| "-rpath #{p}" }
                                                      .join(" ")
      # OpenHarmony: `zig build` resolves library search paths from `NIX_LDFLAGS`,
      # and does not treat an rpath as a search path the way a linker does.
      ENV["NIX_LDFLAGS"] = ENV["NIX_LDFLAGS"].gsub("-rpath ", "-L") if OS.ohos?
    end

    if OS.ohos?
      install_ohos
      return
    end

    args = ["-DZIG_SHARED_LLVM=ON"]
    args << "-DZIG_TARGET_MCPU=#{Hardware.zig_cpu(ENV.effective_arch)}" if build.bottle?

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"hello.zig").write <<~ZIG
      const std = @import("std");
      pub fn main(init: std.process.Init) !void {
          try std.Io.File.stdout().writeStreamingAll(init.io, "Hello, world!");
      }
    ZIG
    system bin/"zig", "build-exe", "hello.zig"
    assert_equal "Hello, world!", shell_output("./hello")

    arches = ["aarch64", "x86_64"]
    systems = ["macos", "linux"]
    arches.each do |arch|
      systems.each do |os|
        # OpenHarmony's `llvm` keg only contains the AArch64 target, so only the
        # Linux/aarch64 combination can be produced there.
        next if OS.ohos? && (arch == "x86_64" || os == "macos")

        system bin/"zig", "build-exe", "hello.zig", "-target", "#{arch}-#{os}", "--name", "hello-#{arch}-#{os}"
        assert_path_exists testpath/"hello-#{arch}-#{os}"
        file_output = shell_output("file --brief hello-#{arch}-#{os}").strip
        if os == "linux"
          assert_match(/\bELF\b/, file_output)
          if OS.ohos?
            # OpenHarmony's `file` reports `arm64` rather than `aarch64`.
            assert_match(/\b(?:#{arch.tr("_", "-")}|arm64)\b/, file_output)
          else
            assert_match(/\b#{arch.tr("_", "-")}\b/, file_output)
          end
        else
          assert_match(/\bMach-O\b/, file_output)
          expected_arch = (arch == "aarch64") ? "arm64" : arch
          assert_match(/\b#{expected_arch}\b/, file_output)
        end
      end
    end

    # OpenHarmony: the compiler is built for `aarch64-linux-ohos` rather than the
    # plain musl ABI its ELF interpreter would otherwise be detected as.
    assert_match "aarch64-linux", shell_output("#{bin}/zig env") if OS.ohos?

    native_os = OS.mac? ? "macos" : OS.kernel_name.downcase
    native_arch = Hardware::CPU.arm? ? "aarch64" : Hardware::CPU.arch
    assert_equal "Hello, world!", shell_output("./hello-#{native_arch}-#{native_os}") unless OS.ohos?

    # error: 'TARGET_OS_IPHONE' is not defined, evaluates to 0
    # https://github.com/ziglang/zig/issues/10377
    ENV.delete "CPATH"
    (testpath/"hello.c").write <<~C
      #include <stdio.h>
      int main() {
        fprintf(stdout, "Hello, world!");
        return 0;
      }
    C
    system bin/"zig", "cc", "hello.c", "-o", "hello-c"
    assert_equal "Hello, world!", shell_output("./hello-c")
    # OpenHarmony: a native C build links the system libc dynamically, the way
    # the SDK's clang does, instead of vendoring Zig's own static musl.
    assert_match(/dynamic/, shell_output("file --brief hello-c")) if OS.ohos?

    # Regression test for `zig ar` creating a new archive.
    # https://github.com/Homebrew/homebrew-core/issues/278849
    system bin/"zig", "cc", "-c", "hello.c", "-o", "hello.o"
    system bin/"zig", "ar", "rcs", "test.a", "hello.o"
    assert_path_exists testpath/"test.a"

    return unless OS.mac?

    # Guards against `zig` vendoring its own libc++. Before removing,
    # confirm the binary has no private libc++ of its own.
    # https://github.com/Homebrew/homebrew-core/issues/278849
    require "utils/linkage"
    library = "/usr/lib/libc++.1.dylib"
    assert Utils.binary_linked_to_library?(bin/"zig", library), "No linkage with #{library}!"
  end

  private

  def install_ohos
    triple = "aarch64-linux-ohos"
    ohos_sdk_native = formula_opt_prefix("ohos-sdk-native")
    sysroot = ohos_sdk_native/"sysroot"
    crt_dir = sysroot/"usr/lib"/triple
    odie "OHOS sysroot is missing #{crt_dir}!" unless crt_dir.directory?

    # The clang resource directory holds `clang_rt.crtbegin.o`/`clang_rt.crtend.o`
    # and the `libc++.so` linker script pointing at `libc++_shared.so`.
    resource_dir = Pathname.glob(ohos_sdk_native/"llvm/lib/clang/*").max
    odie "OHOS clang resource directory not found!" if resource_dir.nil?
    clang_rt_dir = resource_dir/"lib"/triple
    odie "OHOS clang runtime directory is missing #{clang_rt_dir}!" unless clang_rt_dir.directory?

    # `zig1`/`zig2` are built for the host's plain `aarch64-linux` (musl) ABI, so
    # the libc installation of the `aarch64-linux-ohos` target is passed in
    # through a descriptor file instead of being detected natively.
    (buildpath/"ohos-libc.txt").write <<~EOS
      include_dir=#{sysroot}/usr/include
      sys_include_dir=#{sysroot}/usr/include/#{triple}
      crt_dir=#{crt_dir}
      msvc_lib_dir=
      kernel32_lib_dir=
      cc_dir=#{clang_rt_dir}
      darwin_sdk_dir=
    EOS
    ENV["ZIG_LIBC"] = (buildpath/"ohos-libc.txt").to_s

    # cmake builds the whole bootstrapping chain (`zig1` -> `zig2` -> stage3),
    # but with the stage3 target overridden to OpenHarmony. `ZIG_USE_LLVM_CONFIG`
    # has to be set explicitly because the CMake logic only uses `llvm-config`
    # for the `native` target, and the hardcoded cross-compiling library list
    # cannot be satisfied by the AArch64-only `llvm` keg.
    args = [
      "-DZIG_SHARED_LLVM=ON",
      "-DZIG_TARGET_TRIPLE=#{triple}",
      "-DZIG_USE_LLVM_CONFIG=ON",
      # The language reference is generated by compiling and running every
      # `doc/langref/*.zig` example; six of them cross compile to wasm32/x86_64,
      # which the AArch64-only `llvm` keg cannot do, so skip it.
      "-DZIG_EXTRA_BUILD_ARGS=-Dno-langref",
      # The versioned `lld@22` keg is not on the default search path on OpenHarmony.
      "-DCMAKE_LIBRARY_PATH=#{formula_opt_lib("lld@22")}",
    ]
    args << "-DZIG_TARGET_MCPU=#{Hardware.zig_cpu(ENV.effective_arch)}" if build.bottle?
    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end
end
