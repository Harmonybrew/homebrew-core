class Doxygen < Formula
  desc "Generate documentation for several programming languages"
  homepage "https://www.doxygen.nl/"
  url "https://doxygen.nl/files/doxygen-1.18.0.src.tar.gz"
  mirror "https://downloads.sourceforge.net/project/doxygen/rel-1.18.0/doxygen-1.18.0.src.tar.gz"
  sha256 "a1deed70a6785bbec95a2b2a9e419dc7f7b223a9d74a8644ae611c8e2dcdd354"
  license "GPL-2.0-only"
  revision 1
  compatibility_version 1
  head "https://github.com/doxygen/doxygen.git", branch: "master"

  livecheck do
    url "https://www.doxygen.nl/download.html"
    regex(/href=.*?doxygen[._-]v?(\d+(?:\.\d+)+)[._-]src\.t/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "52c3a0c3f5101b39b908f10e8672f3f54a3e0539aedec5c506b6f608db6e42d4"
  end

  depends_on "bison" => :build
  depends_on "cmake" => :build
  depends_on "fmt" unless OS.ohos?
  depends_on "spdlog" unless OS.ohos?

  uses_from_macos "flex" => :build, since: :big_sur
  uses_from_macos "python" => :build
  uses_from_macos "sqlite" unless OS.ohos?

  if OS.ohos?
    # OHOS's toolchain cannot compile this C++17 structured binding in dotrunner.cpp.
    patch do
      file "Patches/doxygen/structured_binding.patch"
    end

    # The OHOS toolchain cannot link doxygen with LTO, so turn interprocedural optimization off.
    patch do
      file "Patches/doxygen/disable_lto.patch"
    end
  end

  def install
    if OS.ohos?
      system "cmake", "-S", ".", "-B", "build",
                      "-DPython_EXECUTABLE=#{which("python3")}",
                      *std_cmake_args
      system "cmake", "--build", "build"
      system "cmake", "--install", "build"

      system "cmake", "-S", ".", "-B", "build", "-Dbuild_doc=1", *std_cmake_args
      man1.install buildpath.glob("build/man/*.1")
    else
      # Remove bundled dependencies
      rm_r(%w[
        deps/fmt
        deps/spdlog
        deps/sqlite3
      ])

      args = %W[
        -DPython_EXECUTABLE=#{which("python3")}
        -Duse_sys_fmt=ON
        -Duse_sys_spdlog=ON
        -Duse_sys_sqlite3=ON
      ]

      system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
      system "cmake", "--build", "build"
      system "cmake", "--install", "build"
    end
  end

  test do
    system bin/"doxygen", "-g"
    system bin/"doxygen", "Doxyfile"
  end
end
