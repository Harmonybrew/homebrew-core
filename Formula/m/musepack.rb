class Musepack < Formula
  desc "Audio compression format and tools"
  homepage "https://www.musepack.net/"
  url "https://files.musepack.net/source/musepack_src_r475.tar.gz"
  version "r475"
  sha256 "a4b1742f997f83e1056142d556a8c20845ba764b70365ff9ccf2e3f81c427b2b"
  license all_of: [
    "BSD-3-Clause", # mpc2sv8, mpccut, mpcdec, mpcgain, wavcmp
    "LGPL-2.1-or-later", # mpcenc
    "GPL-2.0-or-later", # mpcchap
    "Zlib", # common/huffman-bcl.c
  ]
  compatibility_version 1

  livecheck do
    url "https://www.musepack.net/index.php?pg=src"
    regex(/href=.*?musepack(?:[._-]src)?[._-](r\d+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e6da8f8660e3297e1585f592869b9cbefb87bc6e2cfd616bbaa08a8ba9dd59bf"
  end

  depends_on "cmake" => :build
  depends_on "libcuefile"
  depends_on "libreplaygain"

  resource "test-mpc", :test do
    url "https://fate-suite.ffmpeg.org/musepack/inside-mp8.mpc"
    sha256 "62ee2237bd95e7704d9835abb6bcca694e5a29ba8ea76d34cb6ecdac0e8b5fac"
  end

  # Backport upstream fixes from SVN for `-fno-common` and installing shared library
  patch :p0 do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/387bb81ddd33238404a43182d6daf36de73247e9/Patches/musepack/r479.patch"

    sha256 "efef0421e3bb25c065c5e77d6c2e4bcdcc89fbcb03c7a7cfd7565ee5478fc8ba"
  end
  patch :p0 do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/387bb81ddd33238404a43182d6daf36de73247e9/Patches/musepack/r482.patch"

    sha256 "b147cc7effe9230401a0a865fdea1805be8eb26a24059bb36e39da1012e8da4b"
  end
  patch :p0 do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/387bb81ddd33238404a43182d6daf36de73247e9/Patches/musepack/r491.patch"

    sha256 "9003ff9c3e939dc880cc1ab1a46626eb9cf67a27b2610e7bac0945256bbb5cab"
  end

  # Apply Gentoo patches for fixing parallel build and another `-fno-common` issue
  patch do
    url "https://raw.githubusercontent.com/gentoo/gentoo/f5d4d4995d45baf77c176224b62e424dca037aef/media-sound/musepack-tools/files/musepack-tools-495-fixup-link-depends.patch"
    sha256 "6dbada5a1e90c8fd1fe60084c04e2193cd027c6959ecaf6a37151a674ddb6a77"
    type :unofficial
  end
  patch do
    url "https://raw.githubusercontent.com/gentoo/gentoo/f5d4d4995d45baf77c176224b62e424dca037aef/media-sound/musepack-tools/files/musepack-tools-495-incompatible-pointers.patch"
    sha256 "25b43fa3ad4ae6eef1e483e3b675b521049901809a024e22aa0aee2237501654"
    type :unofficial
  end

  if OS.ohos?
    # OHOS uses a musl libc: it has no glibc x86 <fpu_control.h>, and its
    # <termios.h> does not provide the select() types used by mpcenc.
    patch do
      file "Patches/musepack/0001-ohos-libc-compat.patch"
    end
  end

  allow_network_access! :test

  def install
    system "cmake", "-S", ".", "-B", "build",
                    "-DCMAKE_INSTALL_RPATH=#{rpath}",
                    "-DCMAKE_POLICY_VERSION_MINIMUM=3.5",
                    *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    resource("test-mpc").stage do
      # Harmonybrew CI cannot reach trac.ffmpeg.org, so use the FATE mirror.
      # That sample is longer than the original fixture; trim it to the 441001
      # samples the upstream assertion expects.
      system bin/"mpccut", "-e", "441001", "inside-mp8.mpc", "decodererror.mpc"
      assert_match(/441001 samples decoded in/,
                   shell_output("#{bin}/mpcdec decodererror.mpc 2>&1"))
    end
  end
end
