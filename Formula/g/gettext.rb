class Gettext < Formula
  desc "GNU internationalization (i18n) and localization (l10n) library"
  homepage "https://www.gnu.org/software/gettext/"
  url "https://ftpmirror.gnu.org/gettext/gettext-1.0.tar.gz"
  mirror "https://ftp.gnu.org/gnu/gettext/gettext-1.0.tar.gz"
  sha256 "85d99b79c981a404874c02e0342176cf75c7698e2b51fe41031cf6526d974f1a"
  license all_of: [
    "GPL-3.0-or-later",
    "LGPL-2.1-or-later", # libintl, libasprintf
  ]
  revision 2
  compatibility_version 1

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f773039c3f34ed253c9d84dece4497aa3b7f40b9b04e4fd8c2703d14f95d9c9a"
  end

  # OHOS: `spit` (an LLM/ollama helper, new in gettext 1.0) is not built in C
  # there. Upstream only compiles it in C when `libcurl` and `json-c` are
  # present, and depending on `curl` is impossible here: its dependency tree
  # reaches back into `gettext` (`curl` -> `openldap` -> `util-linux`, and
  # `curl` -> `libpsl` -> `meson` -> `python`, both of which need libintl on
  # OHOS), which would be a dependency cycle. Upstream's fallback is the Python
  # script `spit.py`, which is still installed (it needs the `requests` module).
  depends_on "json-c" unless OS.ohos? # for spit
  depends_on "libunistring"

  uses_from_macos "curl" unless OS.ohos? # for spit
  uses_from_macos "libxml2"
  uses_from_macos "ncurses"

  on_linux do
    depends_on "acl"
  end

  deny_network_access!

  def install
    # Workaround for newer Clang
    ENV.append_to_cflags "-Wno-incompatible-function-pointer-types" if DevelopmentTools.clang_build_version >= 1500

    # macOS iconv implementation is slightly broken since Sonoma.
    # upstream bug report, https://savannah.gnu.org/bugs/index.php?66541
    ENV["am_cv_func_iconv_works"] = "yes" if OS.mac? && MacOS.version >= :sequoia

    args = [
      "--with-libunistring-prefix=#{formula_opt_prefix("libunistring")}",
      "--disable-silent-rules",
      "--with-included-glib",
      "--with-included-libcroco",
      "--with-emacs",
      "--with-lispdir=#{elisp}",
      "--disable-java",
      "--disable-csharp",
      # Don't use VCS systems to create these archives
      "--without-git",
      "--without-cvs",
      "--without-xz",
    ]
    args << if OS.mac?
      # Ship libintl.h. Disabled on linux as libintl.h is provided by glibc
      # https://gcc-help.gcc.gnu.narkive.com/CYebbZqg/cc1-undefined-reference-to-libintl-textdomain
      # There should never be a need to install gettext's libintl.h on
      # GNU/Linux systems using glibc. If you have it installed you've borked
      # your system somehow.
      "--with-included-gettext"
    else
      "--with-libxml2-prefix=#{formula_opt_prefix("libxml2")}"
    end

    system "./configure", *std_configure_args, *args
    system "make"
    ENV.deparallelize # install doesn't support multiple make jobs
    system "make", "install"
  end

  test do
    system bin/"gettext", "test"

    # OHOS: spit is the upstream Python fallback there, which needs the
    # `requests` module and reports a different error (see above).
    assert_match "spit: missing --model option\n", shell_output("#{bin}/spit 2>&1", 1) unless OS.ohos?
  end
end
