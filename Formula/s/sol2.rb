class Sol2 < Formula
  desc "C++ <-> Lua API wrapper with advanced features and top notch performance"
  homepage "https://sol2.readthedocs.io/en/latest/"
  url "https://github.com/ThePhD/sol2/archive/refs/tags/v3.5.0.tar.gz"
  sha256 "86c0f6d2836b184a250fc2907091c076bf53c9603dd291eaebade36cc342e13c"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "fe80c28a12acbad43d09e375f9068b2637e380578a750b80136448459a0be4c0"
  end

  depends_on "cmake" => :build
  depends_on "lua" => [:build, :test]
  depends_on "pkgconf" => :build

  # Add Lua 5.5 support
  patch do
    url "https://github.com/ThePhD/sol2/commit/16a9fabb7ae525d644d3343f15b1de39c8865ecd.patch?full_index=1"
    sha256 "dee0b86ef931000e93f9214e72a8d4803dcf7ffd43365ce07d40184586d10cea"
    type :unofficial
    resolves "https://github.com/ThePhD/sol2/pull/1723"
  end

  patch do
    url "https://github.com/ThePhD/sol2/commit/8f80cd79f60613b96c877cec2bba3efee2a78225.patch?full_index=1"
    sha256 "1f6ca6d8ec416d9e78f48cb67616f4dc4c3af68cf0d266796f3e8e2abaf39bf0"
    type :unofficial
    resolves "https://github.com/ThePhD/sol2/pull/1676"
  end

  deny_network_access!

  def install
    if OS.ohos?
      # OHOS provides math functions in libc and has no separate libm. CMake's
      # FindLua only searches for libm on non-Apple Unix, so an empty
      # LUA_MATH_LIBRARY is needed to avoid a "missing LUA_LIBRARIES" failure.
      system "cmake", "-S", ".", "-B", "build", "-DSOL2_BUILD_LUA=OFF", "-DLUA_MATH_LIBRARY=",
             *std_cmake_args
    else
      system "cmake", "-S", ".", "-B", "build", "-DSOL2_BUILD_LUA=OFF", *std_cmake_args
    end
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.cpp").write <<~CPP
      #include <sol/sol.hpp>
      #include <cassert>

      int main() {
          sol::state lua;
          int x = 0;
          lua.set_function("beep", [&x]{ ++x; });
          lua.script("beep()");
          assert(x == 1);
      }
    CPP

    system ENV.cxx, "test.cpp", "-std=c++17", "-I#{include}",
                    "-L#{formula_opt_lib("lua")}", "-llua", "-o", "test"
    system "./test"
  end
end
