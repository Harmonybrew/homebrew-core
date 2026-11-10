class Sratoolkit < Formula
  desc "Data tools for INSDC Sequence Read Archive"
  homepage "https://github.com/ncbi/sra-tools"
  license all_of: [:public_domain, "GPL-3.0-or-later", "MIT"]
  revision 1

  stable do
    url "https://github.com/ncbi/sra-tools/archive/refs/tags/3.4.1.tar.gz"
    sha256 "874dcbb28b7ebffb5554839254e777b1137b0f0430815bab175068decfe96e98"

    resource "ncbi-vdb" do
      url "https://github.com/ncbi/ncbi-vdb/archive/refs/tags/3.4.1.tar.gz"
      sha256 "2fa0919b2842641ead93eeeb45047e87ca480a543b6e4eda15f94d5187e91c85"

      livecheck do
        formula :parent
      end

      if OS.ohos?
        # OpenHarmony's musl-based libc lacks pthread_cancel(); use ncbi-vdb's
        # portable fallback instead of the glibc path.
        patch do
          file "Patches/sratoolkit/0001-ohos-musl-libc.patch"
        end
      end
    end
  end

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0af6f42418384f8f4140a27181fa707720884d76984b5912280616cc95d201f9"
  end

  head do
    url "https://github.com/ncbi/sra-tools.git", branch: "master"

    resource "ncbi-vdb" do
      url "https://github.com/ncbi/ncbi-vdb.git", branch: "master"
    end
  end

  depends_on "cmake" => :build
  depends_on "hdf5"
  # muslext supplies qsort_r(3), which musl libc does not export.
  depends_on "muslext" if OS.ohos?

  uses_from_macos "libxml2"

  def install
    odie "ncbi-vdb resource needs to be updated" if build.stable? && version != resource("ncbi-vdb").version

    (buildpath/"ncbi-vdb-source").install resource("ncbi-vdb")

    # Need to use HDF 1.10 API: error: too few arguments to function call, expected 5, have 4
    # herr_t h5e = H5Oget_info_by_name( self->hdf5_handle, buffer, &obj_info, H5P_DEFAULT );
    ENV.append_to_cflags "-DH5_USE_110_API"

    extra_cmake_args = []
    if OS.ohos?
      # ncbi-vdb's bundled zstd calls qsort_r; CMake does not propagate
      # CFLAGS from the environment to its compile commands.
      ENV.append "CFLAGS", "-include muslext/qsort_r.h"
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      # libc++ 23 no longer transitively declares getenv/setenv here.
      inreplace "tools/external/driver-tool/util.posix.hpp",
                "#include <cerrno>",
                "#include <cerrno>\n#include <cstdlib>"
      # libc++ 23 no longer transitively declares fill() here.
      inreplace "tools/external/sra-search/searchblock.cpp",
                "#include <cstring>",
                "#include <algorithm>\n#include <cstring>"
      extra_cmake_args = [
        "-DCMAKE_C_FLAGS=#{ENV["CFLAGS"]}",
        "-DCMAKE_EXE_LINKER_FLAGS=#{ENV["LDFLAGS"]}",
      ]
    end

    system "cmake", "-S", "ncbi-vdb-source", "-B", "ncbi-vdb-build", *std_cmake_args,
                    "-DNGS_INCDIR=#{buildpath}/ngs/ngs-sdk", *extra_cmake_args
    system "cmake", "--build", "ncbi-vdb-build"

    system "cmake", "-S", ".", "-B", "sra-tools-build", *std_cmake_args,
                    "-DVDB_BINDIR=#{buildpath}/ncbi-vdb-build",
                    "-DVDB_LIBDIR=#{buildpath}/ncbi-vdb-build/lib",
                    "-DVDB_INCDIR=#{buildpath}/ncbi-vdb-source/interfaces",
                    *extra_cmake_args
    system "cmake", "--build", "sra-tools-build"
    system "cmake", "--install", "sra-tools-build"

    # Remove non-executable files.
    if OS.ohos?
      # ncbi's install script writes its kfg files under /etc/ncbi when run as
      # root, so the non-executable bin/ncbi helper directory may be absent.
      rm_r(bin/"ncbi") if (bin/"ncbi").exist?
    else
      rm_r(bin/"ncbi")
    end
  end

  test do
    # For testing purposes, generate a sample config noninteractively in lieu of running vdb-config --interactive
    # See upstream issue: https://github.com/ncbi/sra-tools/issues/291
    require "securerandom"
    mkdir ".ncbi"
    (testpath/".ncbi/user-settings.mkfg").write "/LIBS/GUID = \"#{SecureRandom.uuid}\"\n"

    assert_match "Read 1 spots for SRR000001", shell_output("#{bin}/fastq-dump -N 1 -X 1 SRR000001")
    assert_match "@SRR000001.1 EM7LVYS02FOYNU length=284", File.read("SRR000001.fastq")
  end
end
