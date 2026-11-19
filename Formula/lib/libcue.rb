class Libcue < Formula
  desc "Cue sheet parser library for C"
  homepage "https://github.com/lipnitsk/libcue"
  url "https://github.com/lipnitsk/libcue/archive/refs/tags/v2.4.3.tar.gz"
  sha256 "ca058ffab917f2ec66f442794f4cf0c75f51702bbeafbebaff8c682e3a8f82e9"
  license "GPL-2.0-only"
  compatibility_version 1

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b71fd54d8d32cb5a6b41767a16af88425f63a902bc4721c10994b306caa277d4"
  end

  depends_on "bison" => :build # Needs bison 2.4+
  depends_on "cmake" => :build

  uses_from_macos "flex" => :build

  deny_network_access!

  if OS.ohos?
    # OHOS musl's tmpfile() uses a hardcoded /data/local/tmp directory that
    # does not exist in the Homebrew build environment. The upstream
    # regression test does not check for a NULL stream and crashes; use an
    # unlinked mkstemp file under /tmp instead.
    patch do
      file "Patches/libcue/0001-ohos-test-tmpfile.patch"
    end
  end

  def install
    system "cmake", "-S", ".", "-B", "build", "-DBUILD_SHARED_LIBS=ON", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    (pkgshare/"tests").install Dir["t/*"]
  end

  test do
    cp_r (pkgshare/"tests").children, testpath
    Dir["*.c"].each do |f|
      system ENV.cc, f, "-o", "test", "-L#{lib}", "-lcue", "-I#{include}"
      system "./test"
      rm "test"
    end
  end
end
