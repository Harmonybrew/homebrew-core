class Ecl < Formula
  desc "Embeddable Common Lisp"
  homepage "https://ecl.common-lisp.dev"
  url "https://ecl.common-lisp.dev/static/files/release/ecl-26.5.5.tgz"
  sha256 "a01a5bcda8c5b73e59dda3494fd13e5fec5db6aa1dad782c3cc3bb57f1633435"
  license "LGPL-2.1-or-later"
  head "https://gitlab.com/embeddable-common-lisp/ecl.git", branch: "develop"

  livecheck do
    url "https://ecl.common-lisp.dev/static/files/release/"
    regex(/href=.*?ecl[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3960d5b2f2f6afc6c74a8dc787d7ed2f1f3372d2166f025bfc244a1ee2a0fd60"
  end

  depends_on "texinfo" => :build # Apple's is too old
  depends_on "bdw-gc"
  depends_on "gmp"

  uses_from_macos "libffi"

  # does not build on macOS 14
  on_macos do
    on_intel do
      depends_on "llvm" => :build if DevelopmentTools.clang_build_version <= 1600

      fails_with :clang do
        build 1600
        cause "Unhandled lisp initialization error"
      end
    end
  end

  patch do
    url "https://gitlab.com/embeddable-common-lisp/ecl/-/commit/59de50b52380132d44bfa05f573544cba0a8c65f.diff"
    sha256 "553982804178fbcc3111474e8ca5319c689141e74c151f3feb6fec78f93ae640"
    type :backport
  end

  deny_network_access!

  def install
    ENV.deparallelize

    # OHOS's musl libc only provides __freadahead in libc.a, so configure's
    # compile-only probe wrongly selects it and the shared link fails.
    ENV["ECL_FILE_CNT"] = "0" if OS.ohos?

    libffi_prefix = if OS.mac?
      MacOS.sdk_path
    else
      formula_opt_prefix("libffi")
    end
    system "./configure", "--enable-threads=yes",
                          "--enable-boehm=system",
                          "--enable-gmp=system",
                          "--with-gmp-prefix=#{formula_opt_prefix("gmp")}",
                          "--with-libffi-prefix=#{libffi_prefix}",
                          "--with-libgc-prefix=#{formula_opt_prefix("bdw-gc")}",
                          "--with-extra-files=#{buildpath}/src/util/side-modules.lsp",
                          *std_configure_args
    ENV["ECL_SIDE_MODULES_PATH"] = "#{HOMEBREW_PREFIX}/lib/ecl-#{version}"
    system "make"
    system "make", "install"
  end

  test do
    (testpath/"simple.cl").write <<~LISP
      (write-line (write-to-string (+ 2 2)))
    LISP
    assert_equal "4", shell_output("#{bin}/ecl -shell #{testpath}/simple.cl").chomp
  end
end
