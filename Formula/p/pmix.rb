class Pmix < Formula
  desc "Process Management Interface for HPC environments"
  homepage "https://openpmix.org/"
  license "BSD-3-Clause-Open-MPI"
  compatibility_version 1

  stable do
    url "https://github.com/openpmix/openpmix/releases/download/v6.1.0/pmix-6.1.0.tar.bz2"
    sha256 "bb9021c8e100a376f5070ecca727f83a29b5f652dfe381793b88daa79a3b98a2"

    # Fix -flat_namespace being used on Big Sur and later.
    # OHOS: this tap does not carry Homebrew's Patches/libtool file, so fetch
    # the pinned upstream copy instead.
    patch do
      url "https://raw.githubusercontent.com/Homebrew/homebrew-core/1cf441a0/Patches/libtool/configure-big_sur.diff"
      sha256 "35acd6aebc19843f1a2b3a63e880baceb0f5278ab1ace661e57a502d9d78c93c"
      type :unofficial
    end
  end

  livecheck do
    url :stable
    strategy :github_releases
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "afbc5b64d060e85e5aae6ce600437dd690274f97259692fc9cf7a57e5952b392"
  end

  head do
    url "https://github.com/openpmix/openpmix.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build

    # Upstream now regenerates the build system when building from git, which
    # needs flex and python.
    uses_from_macos "flex" => :build unless OS.ohos?
    uses_from_macos "python" => :build unless OS.ohos?
  end

  depends_on "hwloc"
  depends_on "libevent"

  # OHOS builds the release tarball with its pre-generated build system and must
  # keep the previous dependency set: upstream now needs perl, and only declares
  # python for HEAD, so add/keep these without changing the OHOS dependency graph.
  uses_from_macos "perl" => :build unless OS.ohos?
  uses_from_macos "python" => :build if OS.ohos?

  on_linux do
    depends_on "zlib-ng-compat"
  end

  def install
    # Avoid references to the Homebrew shims directory
    # OHOS: embed the plain gcc driver instead of the Homebrew shims path.
    cc = OS.ohos? ? "gcc" : ENV.cc
    inreplace "src/runtime/pmix_info_support.c", "PMIX_CC_ABSOLUTE", "\"#{cc}\""

    args = %W[
      --disable-silent-rules
      --enable-ipv6
      --sysconfdir=#{etc}
      --with-hwloc=#{formula_opt_prefix("hwloc")}
      --with-libevent=#{formula_opt_prefix("libevent")}
      --with-sge
    ]

    system "./autogen.pl", "--force" if build.head?
    system "./configure", *args, *std_configure_args
    system "make", "install"
  end

  test do
    # Based on https://github.com/openpmix/openpmix/blob/master/examples/simple.c
    (testpath/"test.c").write <<~'C'
      #include <stdio.h>
      #include <stdlib.h>
      #include <pmix.h>

      static pmix_proc_t myproc;

      int main(void) {
        pmix_status_t rc;

        if (PMIX_SUCCESS != (rc = PMIx_Init(&myproc, NULL, 0))) {
          if (PMIX_ERR_UNREACH != rc) {
            fprintf(stderr, "Client ns %s rank %d: PMIx_Init failed: %s\n", myproc.nspace, myproc.rank,
                    PMIx_Error_string(rc));
            return 1;
          }
        }

        rc = PMIx_Finalize(NULL, 0);
        if (PMIX_SUCCESS != rc) {
          fprintf(stderr, "Finalize failed: %s\n", PMIx_Error_string(rc));
        }

        fflush(stderr);
        return rc;
      }
    C

    system bin/"pmixcc", "test.c", "-o", "test"
    system "./test"

    assert_match version.to_s, shell_output("#{bin}/pmix_info --pretty-print")
  end
end
