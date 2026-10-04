class ArgpStandalone < Formula
  desc "Standalone version of arguments parsing functions from GLIBC"
  homepage "https://github.com/argp-standalone/argp-standalone"
  url "https://github.com/argp-standalone/argp-standalone/archive/refs/tags/1.5.0.tar.gz"
  sha256 "c29eae929dfebd575c38174f2c8c315766092cec99a8f987569d0cad3c6d64f6"
  license all_of: [
    "LGPL-2.1-or-later",
    "LGPL-2.0-or-later", # argp.h, argp-parse.c
    :public_domain,      # mempcpy.c, strchrnul.c
  ]

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "92b0e2655db081d882b9e746196d575014bd41111e1fef21e1a6f134ca04b6bc"
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build
  # Upstream requires macOS because argp is provided by glibc on Linux; OHOS has no
  # glibc, so it must build this standalone copy. Keep the upstream requirement for
  # every other OS and skip it on OHOS.
  depends_on :macos unless OS.ohos? # argp is provided by glibc on Linux

  def install
    system "meson", "setup", "build", *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include <argp.h>

      int main(int argc, char ** argv)
      {
        return argp_parse(0, argc, argv, 0, 0, 0);
      }
    C
    if OS.ohos?
      # OHOS's libc does not provide the gettext symbols argp references, so link libintl.
      system ENV.cc, "test.c", "-L#{lib}", "-largp", "-lintl", "-o", "test"
    else
      system ENV.cc, "test.c", "-L#{lib}", "-largp", "-o", "test"
    end
    system "./test"
  end
end
