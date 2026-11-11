class IncludeWhatYouUse < Formula
  desc "Tool to analyze #includes in C and C++ source files"
  homepage "https://include-what-you-use.org/"
  url "https://include-what-you-use.org/downloads/include-what-you-use-0.27.src.tar.gz"
  sha256 "f6871eeea7dc9741cd00aae546d7514abe84b91ca3d1f096f15095e6ac14875f"
  license "NCSA"
  revision 1
  head "https://github.com/include-what-you-use/include-what-you-use.git", branch: "master"

  # This omits the 3.3, 3.4, and 3.5 versions, which come from the older
  # version scheme like `Clang+LLVM 3.5` (25 November 2014). The current
  # versions are like: `include-what-you-use 0.15 (aka Clang+LLVM 11)`
  # (21 November 2020).
  livecheck do
    url "https://include-what-you-use.org/downloads/"
    regex(/href=.*?include-what-you-use[._-]v?((?!3\.[345])\d+(?:\.\d+)+)[._-]src\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4fced4f38c4433f783c3d5727157406f88e7a21f0762e7847147845b3bf27463"
  end

  depends_on "cmake" => :build
  depends_on "lld" => :build if OS.ohos?
  depends_on "llvm"
  uses_from_macos "ncurses"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  def llvm
    deps.map(&:to_formula).find { |f| f.name.match?(/^llvm(@\d+(\.\d+)*)?$/) }
  end

  deny_network_access!

  if OS.ohos?
    # IWYU is installed away from Clang, so its driver cannot locate the
    # libc++ headers next to the LLVM resource directory. Teach it to do so.
    patch do
      file "Patches/include-what-you-use/0001-ohos-libcxx-include-paths.patch"
    end
  end

  def install
    if OS.ohos?
      # llvm provides the target libc++_shared.so; keep a private copy so the
      # installed iwyu does not depend on the build-only llvm runtime.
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
    resource_dir.sub! llvm.prefix.realpath, llvm.opt_prefix

    args = %W[
      -DIWYU_RESOURCE_RELATIVE_TO=iwyu
      -DIWYU_RESOURCE_DIR=#{Pathname(resource_dir).relative_path_from(bin)}
    ]

    if OS.ohos?
      # OHOS SDK ships a partial LLVM 15 CMake package that shadows the `llvm`
      # formula through CMAKE_PREFIX_PATH, so select the formula's configs.
      args << "-DLLVM_DIR=#{llvm.opt_lib}/cmake/llvm"
      args << "-DClang_DIR=#{llvm.opt_lib}/cmake/clang"
    end

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"direct.h").write <<~C
      #include <stddef.h>
      size_t function() { return (size_t)0; }
    C
    (testpath/"indirect.h").write <<~C
      #include "direct.h"
    C
    (testpath/"main.c").write <<~C
      #include "indirect.h"
      int main() {
        return (int)function();
      }
    C
    expected_output = <<~EOS
      main.c should add these lines:
      #include "direct.h"  // for function

      main.c should remove these lines:
      - #include "indirect.h"  // lines 1-1

      The full include-list for main.c:
      #include "direct.h"  // for function
      ---
    EOS
    assert_match expected_output,
      shell_output("#{bin}/include-what-you-use main.c 2>&1")

    mapping_file = "#{llvm.opt_include}/c++/v1/libcxx.imp"
    (testpath/"main.cc").write <<~CPP
      #include <iostream>
      int main() {
        std::cout << "Hello, world!" << std::endl;
        return 0;
      }
    CPP
    expected_output = <<~EOS
      (main.cc has correct #includes/fwd-decls)
    EOS
    assert_match expected_output,
      shell_output("#{bin}/include-what-you-use main.cc -Xiwyu --mapping_file=#{mapping_file} 2>&1")
  end
end
