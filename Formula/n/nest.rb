class Nest < Formula
  desc "Neural Simulation Tool (NEST) with Python3 bindings (PyNEST)"
  homepage "https://www.nest-simulator.org/"
  url "https://github.com/nest/nest-simulator/archive/refs/tags/v3.11.tar.gz"
  sha256 "1124dd5cbbfb4c4523f73530131f66893d95a68321792ba2183de2d329bdcd61"
  license "GPL-2.0-or-later"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1271921fb1bab9a5b8f35799b7d38ce2a6fd80bbbf6ddd39b695a021568cc200"
  end

  depends_on "cmake" => :build
  depends_on "cython" => :build
  depends_on "gsl"
  depends_on "libtool"
  depends_on "numpy"
  depends_on "python@3.15"

  on_macos do
    depends_on "libomp"
  end

  deny_network_access!

  if OS.ohos?
    # OHOS SDK libc++ 15 does not implement std::views::keys.
    patch do
      file "Patches/nest/0001-ohos-libcxx-ranges-keys.patch"
    end
  end

  def install
    # Keep building without Boost and drop options newly rejected as unknown
    system "cmake", "-S", ".", "-B", "build", "-Dwith-boost=OFF",
                    *std_cmake_args.reject { |s| s["BUILD_TESTING"] || s["CCACHE_FOUND"] }
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    # Replace internally accessible gcc with externally accessible version
    # in nest-config if required
    inreplace bin/"nest-config", Superenv.shims_path/ENV.cxx, ENV.cxx
  end

  def caveats
    <<~EOS
      The PyNEST bindings and its dependencies are installed with the python@#{Language::Python.major_minor_version python3} formula.
      If you want to use PyNEST, use the Python interpreter from this path:

          #{python3.dirname}

      You may want to add this to your PATH.
    EOS
  end

  test do
    system bin/"nest-config", "--version"

    # check whether NEST is importable form python
    system python3, "-c", "'import nest'"
  end
end
