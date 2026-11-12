class GnustepBase < Formula
  desc "Library of general-purpose, non-graphical Objective C objects"
  homepage "https://www.gnustep.org/"
  url "https://github.com/gnustep/libs-base/releases/download/base-1_31_1/gnustep-base-1.31.1.tar.gz"
  sha256 "e7546f1c978a7c75b676953a360194a61e921cb45a4804497b4f346a460545cd"
  license "GPL-2.0-or-later"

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
    sha256 cellar: :any_skip_relocation, arm64_ohos: "275bae3f00269c0c387dec076c0b69677a462970f61327fa0fdac29c3183a214"
  end

  depends_on "gnustep-make" => :build
  depends_on "pkgconf" => :build
  depends_on "curl" if OS.ohos?
  depends_on "gmp"
  depends_on "gnutls"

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
    depends_on "zstd"
  end

  fails_with :gcc do
    cause "GCC Objective-C support is insufficient"
  end

  patch do
    url "https://github.com/gnustep/libs-base/commit/bace6f54fd5fb882cb3adc79c87cc82d5c6d9c70.patch?full_index=1"
    sha256 "7b8a8a4465c5807ff6df48a23b9a3085eaa7ff0fef44bf8aeb4c7d9d05df10bf"
    type :backport
    resolves "https://github.com/gnustep/libs-base/issues/589"
  end

  if OS.ohos?
    # OHOS ships a STREAMS compatibility header without isastream(); the
    # configure test already reports that STREAMS modules are unavailable.
    patch do
      file "Patches/gnustep-base/0001-nstask-stropts-availability.patch"
    end

    # OHOS finalizes the libobjc2 weak-reference table before atexit handlers,
    # so avoid releasing weakly-observed objects during exit cleanup.
    patch do
      file "Patches/gnustep-base/0002-ohos-skip-unstable-atexit-cleanup.patch"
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
      ENV["ICU_CFLAGS"] = "-I#{sdk}/usr/include"
      ENV["ICU_LIBS"] = "-L#{sdk}/usr/lib -licucore"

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
