class Kcov < Formula
  desc "Code coverage tester for compiled programs, Python, and shell scripts"
  homepage "https://simonkagstrom.github.io/kcov/"
  url "https://github.com/SimonKagstrom/kcov/archive/refs/tags/v44.tar.gz"
  sha256 "b3842b5d918699e2ce428be4c8e8232dc4083e2b28a16bf3ecb1d226e25fdb85"
  license "GPL-2.0-or-later"
  head "https://github.com/SimonKagstrom/kcov.git", branch: "master"

  # We check the Git tags because, as of writing, the "latest" release on GitHub
  # is a prerelease version (`pre-v40`), so we can't rely on it being correct.
  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)*)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1ea1a91b25199ec495aee092eeac2012ba8eeb001a75039ae008a0d10980a401"
  end

  if OS.ohos?
    # OHOS uses musl libc, where libdl and libm are part of libc itself,
    # so adjust the CMake lookup.
    patch do
      file "Patches/kcov/0001-ohos-musl-support.patch"
    end
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build

  depends_on "dwarfutils"
  depends_on "openssl@4"

  uses_from_macos "python" => :build
  uses_from_macos "curl"

  on_linux do
    depends_on "elfutils"
    depends_on "zlib-ng-compat"
  end

  allow_network_access! :test

  def install
    system "cmake", "-S", ".", "-B", "build", "-DSPECIFY_RPATH=ON", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"hello.bash").write <<~BASH
      #!/bin/bash
      echo "Hello, world!"
    BASH

    system bin/"kcov", testpath/"out", testpath/"hello.bash"
    assert_path_exists testpath/"out/hello.bash/coverage.json"
  end
end
