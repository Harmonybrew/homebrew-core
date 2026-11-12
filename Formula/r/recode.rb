class Recode < Formula
  desc "Convert character set (charsets)"
  homepage "https://github.com/rrthomas/recode"
  url "https://github.com/rrthomas/recode/releases/download/v3.7.17/recode-3.7.17.tar.gz"
  sha256 "1b0aebe7283b79ff46bc0a06ee21faf65b4d0b304632cbc855721c25583d8ea3"
  license "GPL-3.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "229aeaa2a0811db6bcfdd78b9a19f3c287874156f2615929530dc9e022d4ca42"
  end

  uses_from_macos "python" => :build

  on_macos do
    depends_on "gettext"
  end

  # OHOS's musl libc has no built-in gettext, so link against the Homebrew keg for NLS.
  depends_on "gettext" if OS.ohos?

  if OS.ohos?
    # OHOS's <string.h> declares basename() without a prototype; avoid the
    # conflicting <libgen.h> and declare the only function used, dirname().
    patch do
      file "Patches/recode/0001-ohos-libgen-basename.patch"
    end
  end

  deny_network_access!

  def install
    ENV.append "LDFLAGS", "-lintl" if OS.ohos?

    system "./configure", "--disable-silent-rules", *std_configure_args
    system "make", "install"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/recode --version")
  end
end
