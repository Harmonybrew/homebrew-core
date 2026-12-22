class GnustepBase < Formula
  desc "Library of general-purpose, non-graphical Objective C objects"
  homepage "https://www.gnustep.org/"
  url "https://github.com/gnustep/libs-base/releases/download/base-1_32_0/gnustep-base-1.32.0.tar.gz"
  sha256 "65222e80a9f2afec40da2f1080f0c66a65a065706398ad6d87a0f7c127ca629e"
  license "GPL-2.0-or-later"
  compatibility_version 1

  livecheck do
    url :stable
    regex(/^\D*?(\d+(?:[._]\d+)+)$/i)
    strategy :github_latest do |json, regex|
      match = json["tag_name"]&.match(regex)
      next if match.blank?

      match[1].tr("_", ".")
    end
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0a86105cdce623187000dad870a31776650b8f2a196e548c3e704ada3be7d746"
  end

  depends_on "gnustep-make" => :build
  depends_on "pkgconf" => :build
  depends_on "curl" if OS.ohos?
  depends_on "gmp"
  depends_on "gnutls"
  depends_on "zstd"

  uses_from_macos "llvm" => :build
  uses_from_macos "libffi"
  # OHOS musl's built-in iconv lacks //TRANSLIT and many required encodings.
  uses_from_macos "libiconv" if OS.ohos?
  uses_from_macos "libxml2"
  uses_from_macos "libxslt"

  on_system :linux, macos: :big_sur_or_older do
    depends_on "icu4c@79"
  end

  on_linux do
    depends_on "libobjc2"
    depends_on "zlib-ng-compat"
  end

  fails_with :gcc do
    cause "GCC Objective-C support is insufficient"
  end

  # Fix building the Additions library on macOS
  patch do
    url "https://github.com/gnustep/libs-base/commit/828d726c82aab4b79dc4f553bee3acb41c47941f.patch?full_index=1"
    sha256 "8246b420510efff45eeb1fa6c06c7ec0fb1e62ecc38fbcce9ce93007fea4e35d"
    type :backport
    resolves "https://github.com/gnustep/libs-base/pull/938"
  end

  if OS.ohos?
    # OHOS ships a STREAMS compatibility header without isastream(); the
    # configure test already reports that STREAMS modules are unavailable.
    patch do
      file "Patches/gnustep-base/0001-nstask-stropts-availability.patch"
    end

    # Installation must not modify /etc/services on the build host.
    patch do
      file "Patches/gnustep-base/0003-ohos-skip-etc-services.patch"
    end
  end

  deny_network_access!

  def install
    ENV.prepend_path "PATH", formula_opt_libexec("gnustep-make")
    ENV["GNUSTEP_MAKEFILES"] = if OS.mac?
      formula_opt_prefix("gnustep-make")/"Library/GNUstep/Makefiles"
    else
      Formula["gnustep-make"].share/"GNUstep/Makefiles"
    end

    if OS.mac? && MacOS.version > :big_sur && (sdk = MacOS.sdk_path)
      ENV["ICU_I18N_CFLAGS"] = "-I#{sdk}/usr/include"
      ENV["ICU_I18N_LIBS"] = "-L#{sdk}/usr/lib -licucore"

      # Fix compile with newer Clang
      ENV.append_to_cflags "-Wno-implicit-function-declaration" if DevelopmentTools.clang_build_version >= 1403
    end

    # Don't let gnustep-base try to install its makefiles in cellar of gnustep-make.
    inreplace "Makefile.postamble", "$(DESTDIR)$(GNUSTEP_MAKEFILES)", share/"GNUstep/Makefiles"

    if OS.ohos?
      # Point configure at GNU libiconv since the OHOS libc iconv is incomplete.
      system "./configure", "--disable-silent-rules", *std_configure_args,
             "--with-libiconv-include=#{formula_opt_include("libiconv")}",
             "--with-libiconv-library=#{formula_opt_lib("libiconv")}"
    else
      system "./configure", "--disable-silent-rules", *std_configure_args
    end
    system "make", "install", "GNUSTEP_HEADERS=#{include}",
                              "GNUSTEP_LIBRARY=#{share}",
                              "GNUSTEP_LOCAL_DOC_MAN=#{man}",
                              "GNUSTEP_LOCAL_LIBRARIES=#{lib}",
                              "GNUSTEP_LOCAL_RESOURCES=#{share}",
                              *(["GNUSTEP_SKIP_ETC_SERVICES=1"] if OS.ohos?),
                              "GNUSTEP_LOCAL_TOOLS=#{bin}"
  end

  test do
    (testpath/"test.xml").write <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <test>
        <text>I'm an XML document.</text>
      </test>
    XML

    assert_match "Validation failed: no DTD found", shell_output("#{bin}/xmlparse test.xml 2>&1")
  end
end
