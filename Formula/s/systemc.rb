class Systemc < Formula
  desc "Core SystemC language and examples"
  homepage "https://systemc.org/overview/systemc/"
  url "https://github.com/accellera-official/systemc/archive/refs/tags/3.0.2.tar.gz"
  sha256 "9b3693ed286aab958b9e5d79bb0ad3bc523bbc46931100553275352038f4a0c4"
  license "Apache-2.0"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d4390b53012310806304804d5d4485f1ecf3b855723f4999615b04f83241903c"
  end

  # HarmonyOS keeps the autotools toolchain it was packaged with; upstream
  # migrated this formula to CMake at the same 3.0.2 version.
  if OS.ohos?
    depends_on "autoconf" => :build
    depends_on "autoconf-archive" => :build
    depends_on "automake" => :build
    depends_on "doxygen" => :build
    depends_on "libtool" => :build
  else
    depends_on "cmake" => :build
  end

  deny_network_access!

  def install
    if OS.ohos?
      # Keep the autotools build so the HarmonyOS build is byte-for-byte the
      # same as before the upstream CMake migration.
      ENV.append "CXXFLAGS", "-std=gnu++17"
      system "autoreconf", "--force", "--install", "--verbose"
      system "./configure", "--with-unix-layout", *std_configure_args
      system "make", "install"
    else
      system "cmake", "-S", ".", "-B", "build", *std_cmake_args
      system "cmake", "--build", "build"
      system "cmake", "--install", "build"
    end
  end

  test do
    (testpath/"test.cpp").write <<~CPP
      #include "systemc.h"

      int sc_main(int argc, char *argv[]) {
        return 0;
      }
    CPP
    system ENV.cxx, "-std=gnu++17", "-L#{lib}", "-lsystemc", "test.cpp"
    system "./a.out"
  end
end
