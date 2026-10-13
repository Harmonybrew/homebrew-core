class R < Formula
  desc "Software environment for statistical computing"
  homepage "https://www.r-project.org/"
  url "https://cran.r-project.org/src/base/R-4/R-4.6.1.tar.gz"
  sha256 "4da6e61d2c0aac5f14a2e7e432cb5fcc269efe83da4293050ba7f03dff4e2cf4"
  license "GPL-2.0-or-later"
  compatibility_version 2

  livecheck do
    url "https://cran.rstudio.com/banner.shtml"
    regex(%r{href=(?:["']?|.*?/)R[._-]v?(\d+(?:\.\d+)+)\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "444c02b680e9b906ded530a7ddd02dda6d857de3f3bd3dee46fb230e93b9b833"
  end

  depends_on "pkgconf" => :build
  depends_on "cairo"
  depends_on "gcc" # for gfortran
  depends_on "jpeg-turbo"
  depends_on "libpng"
  depends_on "libx11"
  depends_on "openblas"
  depends_on "pcre2"
  depends_on "readline"
  depends_on "tcl-tk"
  depends_on "xz"
  depends_on "zstd"

  uses_from_macos "bzip2"
  uses_from_macos "curl"

  on_macos do
    depends_on "fontconfig"
    depends_on "freetype"
    depends_on "gettext"
    depends_on "libxau"
    depends_on "libxcb"
    depends_on "libxdmcp"
    depends_on "libxext"
    depends_on "libxrender"
    depends_on "pixman"
  end

  on_linux do
    depends_on "glib"
    depends_on "icu4c@78"
    depends_on "libtirpc"
    depends_on "libxt"
    depends_on "pango"
    depends_on "zlib-ng-compat"
  end

  # needed to preserve executable permissions on files without shebangs
  skip_clean "lib/R/bin", "lib/R/doc"
  skip_clean "lib/R/site-library"

  def install
    # `configure` doesn't like curl 8+, but convince it that everything is ok.
    # TODO: report this upstream.
    ENV["r_cv_have_curl728"] = "yes"

    if OS.ohos?
      # OHOS: OpenHarmony's libc reads time zones from a packed tzdata file
      # (`/etc/zoneinfo/tzdata`) that only the device image ships, so the
      # configure probe for mktime/gmtime/localtime around 2020 cannot find a
      # zone database here and aborts the build. The probe only guards against
      # 32-bit time_t bugs, which do not apply to this 64-bit target, so answer
      # it up front.
      ENV["r_cv_working_mktime"] = "yes"
    end

    args = [
      "--prefix=#{prefix}",
      "--enable-memory-profiling",
      "--with-tcl-config=#{formula_opt_lib("tcl-tk")}/tclConfig.sh",
      "--with-tk-config=#{formula_opt_lib("tcl-tk")}/tkConfig.sh",
      "--with-blas=-L#{formula_opt_lib("openblas")} -lopenblas",
      "--enable-R-shlib",
      "--disable-java",
      "--with-cairo",
      # This isn't necessary to build R, but it's saved in Makeconf
      # and helps CRAN packages find gfortran when Homebrew may not be
      # in PATH (e.g. under RStudio, launched from Finder)
      "FC=#{formula_opt_bin("gcc")}/gfortran",
    ]

    if OS.mac?
      args << "--without-x"
      args << "--with-aqua"
    else
      args << "--libdir=#{lib}" # avoid using lib64 on CentOS

      # Avoid references to homebrew shims
      args << "LD=ld"

      # If LDFLAGS contains any -L options, configure sets LD_LIBRARY_PATH to
      # search those directories. Remove -LHOMEBREW_PREFIX/lib from LDFLAGS.
      ENV.remove "LDFLAGS", "-L#{HOMEBREW_PREFIX}/lib"

      ENV.append "CPPFLAGS", "-I#{formula_opt_include("libtirpc")}/tirpc"
      ENV.append "LDFLAGS", "-L#{formula_opt_lib("libtirpc")}"

      if OS.ohos?
        # OHOS: the OHOS SDK ships a stub libz.so (every symbol shares one
        # address) that both the linker and the runtime loader reach before
        # Homebrew's zlib-ng-compat. R compiles its own gzio.c against
        # <zlib.h>, so mixing the two leaves inflateInit2() returning garbage
        # and every gzfile() connection failing (which breaks package loading,
        # .rds/.rdb files and read.dcf). Pin the header and the library to the
        # real zlib.
        ENV.append "CPPFLAGS", "-I#{formula_opt_include("zlib-ng-compat")}"
        ENV.append "LDFLAGS", "-L#{formula_opt_lib("zlib-ng-compat")}"
      end
    end

    # Help CRAN packages find gettext and readline
    ["gettext", "readline", "xz"].each do |f|
      ENV.append "CPPFLAGS", "-I#{formula_opt_include(f)}"
      ENV.append "LDFLAGS", "-L#{formula_opt_lib(f)}"
    end

    ENV["TZ"] = "UTC"
    system "./configure", *args
    system "make"
    ENV.deparallelize do
      system "make", "install"
    end

    system "make", "-C", "src/nmath/standalone"
    ENV.deparallelize do
      system "make", "-C", "src/nmath/standalone", "install"
    end

    r_home = lib/"R"

    # make Homebrew packages discoverable for R CMD INSTALL
    inreplace r_home/"etc/Makeconf" do |s|
      s.gsub!(/^CPPFLAGS =.*/, "\\0 -I#{HOMEBREW_PREFIX}/include")
      s.gsub!(/^LDFLAGS =.*/, "\\0 -L#{HOMEBREW_PREFIX}/lib")
      s.gsub!(/.LDFLAGS =.*/, "\\0 $(LDFLAGS)")
    end

    include.install_symlink Dir[r_home/"include/*"]
    lib.install_symlink Dir[r_home/"lib/*"]

    # avoid triggering mandatory rebuilds of r when gcc is upgraded
    inreplace lib/"R/etc/Makeconf", Formula["gcc"].prefix.realpath,
                                    formula_opt_prefix("gcc"),
                                    audit_result: OS.mac?

    # `lib/R` is a :mkpath link directory
    short_version = Utils.safe_popen_read(bin/"Rscript", "-e", "cat(as.character(getRversion()[1,1:2]))")
    site_library = lib/"R"/short_version/"site-library"
    site_library.mkpath
    touch site_library/".keepme"
    site_library_cellar = lib/"R/site-library"
    site_library_cellar.parent.install_symlink HOMEBREW_PREFIX/"lib/R"/short_version/"site-library"
  end

  test do
    assert_equal "[1] 2", shell_output("#{bin}/Rscript -e 'print(1+1)'").chomp
    assert_equal shared_library(""), shell_output("#{bin}/R CMD config DYLIB_EXT").chomp
    system bin/"Rscript", "-e", "if(!capabilities('cairo')) stop('cairo not available')"

    system bin/"Rscript", "-e", "install.packages('gss', '.', 'https://cloud.r-project.org')"
    assert_path_exists testpath/"gss/libs/gss.so", "Failed to install gss package"

    winsys = "[1] \"aqua\""
    if OS.linux?
      return if ENV["HOMEBREW_GITHUB_ACTIONS"]

      if OS.ohos?
        # OHOS has no X server, so tcltk loads Tcl but cannot load Tk and the
        # windowingsystem query below cannot run. Exercise Tcl instead.
        assert_match(/^\[1\] "\d+(\.\d+)+"$/,
                     shell_output("#{bin}/Rscript -e 'library(tcltk)' " \
                                  "-e 'tclvalue(.Tcl(\"info tclversion\"))'").chomp)
        return
      end

      winsys = "[1] \"x11\""
    end
    assert_equal winsys,
                 shell_output("#{bin}/Rscript -e 'library(tcltk)' -e 'tclvalue(.Tcl(\"tk windowingsystem\"))'").chomp
  end
end
