class OpenjdkAT21 < Formula
  desc "Development kit for the Java programming language"
  homepage "https://openjdk.org/"
  url "https://github.com/openjdk/jdk21u/archive/refs/tags/jdk-21.0.13.1-ga.tar.gz"
  sha256 "222ab0f4f790dc93fc244eca0bafaa60976154141cc77ccbd83e5012c6ce8b8d"
  license "GPL-2.0-only" => { with: "Classpath-exception-2.0" }
  compatibility_version 1

  livecheck do
    url :stable
    regex(/^jdk[._-]v?(21(?:\.\d+)*)-ga$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "01b33bfbc32730c0eb6d8bf372d0d2bb8e9dd60c7641a7cbbf2580492042c3f5"
  end

  keg_only :versioned_formula

  deprecate! date: "2028-09-30", because: :unmaintained
  disable! date: "2031-09-30", because: :unmaintained

  depends_on "autoconf" => :build
  depends_on "pkgconf" => :build
  depends_on "freetype"
  depends_on "giflib"
  depends_on "harfbuzz"
  depends_on "jpeg-turbo"
  depends_on "libpng"
  depends_on "little-cms2"

  uses_from_macos "unzip" => :build
  uses_from_macos "zip" => :build
  uses_from_macos "cups" => :no_linkage

  on_macos do
    depends_on xcode: :build # for metal
  end

  on_linux do
    depends_on "libxt" => :build
    depends_on "alsa-lib"
    depends_on "fontconfig" => :no_linkage
    depends_on "libx11"
    depends_on "libxext"
    depends_on "libxi"
    depends_on "libxrandr" => :no_linkage
    depends_on "libxrender"
    depends_on "libxtst"
    depends_on "zlib-ng-compat"
  end

  # From https://jdk.java.net/archive/
  resource "boot-jdk" do
    on_macos do
      on_arm do
        url "https://download.java.net/java/GA/jdk21.0.2/f2283984656d49d69e91c558476027ac/13/GPL/openjdk-21.0.2_macos-aarch64_bin.tar.gz"
        sha256 "b3d588e16ec1e0ef9805d8a696591bd518a5cea62567da8f53b5ce32d11d22e4"
      end
      on_intel do
        url "https://download.java.net/java/GA/jdk21.0.2/f2283984656d49d69e91c558476027ac/13/GPL/openjdk-21.0.2_macos-x64_bin.tar.gz"
        sha256 "8fd09e15dc406387a0aba70bf5d99692874e999bf9cd9208b452b5d76ac922d3"
      end
    end
    on_linux do
      on_arm do
        if OS.ohos?
          # From BellSoft. OpenHarmony's Linux userland is musl-based, so the
          # upstream glibc boot JDK cannot run there.
          url "https://download.bell-sw.com/java/21.0.11+11/bellsoft-jdk21.0.11+11-linux-aarch64-musl.tar.gz"
          sha256 "6118fce93eb0f595b3ed48252a43e6610fd550b42b7740701212369cd934ce5a"
        else
          url "https://download.java.net/java/GA/jdk21.0.2/f2283984656d49d69e91c558476027ac/13/GPL/openjdk-21.0.2_linux-aarch64_bin.tar.gz"
          sha256 "08db1392a48d4eb5ea5315cf8f18b89dbaf36cda663ba882cf03c704c9257ec2"
        end
      end
      on_intel do
        url "https://download.java.net/java/GA/jdk21.0.2/f2283984656d49d69e91c558476027ac/13/GPL/openjdk-21.0.2_linux-x64_bin.tar.gz"
        sha256 "a2def047a73941e01a73739f92755f86b895811afb1f91243db214cff5bdac3f"
      end
    end
  end

  if OS.ohos?
    # Core OHOS port: teach the JDK build and runtime to recognise the OHOS target.
    patch do
      file "Patches/openjdk@21/0001-platform-ohos.patch"
    end

    patch do
      file "Patches/openjdk@21/0002-hotspot-ohos.patch"
    end

    # The OHOS musl linker ignores a bare RTLD_GLOBAL at dlopen time: a library
    # only lands in the global symbol scope if it carries DF_1_GLOBAL itself
    # (-Wl,-z,global). The launcher dlopens libjvm.so with RTLD_GLOBAL, so mark
    # it to keep the JVM's symbols visible to native libraries dlopened later,
    # as they are on Linux.
    patch do
      file "Patches/openjdk@21/0004-mark-libjvm-global.patch"
    end

    # Same rule for the AWT toolkit library: libawt.so dlopens
    # libawt_headless.so with RTLD_GLOBAL, and libfontmanager.so carries no
    # DT_NEEDED entry for it (JDK-8196516), relying on that global scope to
    # resolve AWTFreeFont. Without DF_1_GLOBAL the toolkit library stays
    # invisible and headless AWT fails to initialize.
    patch do
      file "Patches/openjdk@21/0005-mark-libawt-headless-global.patch"
    end
  end

  def install
    boot_jdk = buildpath/"boot-jdk"
    resource("boot-jdk").stage boot_jdk
    boot_jdk /= "Contents/Home" if OS.mac?
    java_options = ENV.delete("_JAVA_OPTIONS")

    # For boot-jdk (OHOS: expose the Homebrew-prefix libraries to the boot JDK)
    ENV.prepend_path "LD_LIBRARY_PATH", "#{HOMEBREW_PREFIX}/lib" if OS.ohos?

    args = %W[
      --disable-warnings-as-errors
      --with-boot-jdk-jvmargs=#{java_options}
      --with-boot-jdk=#{boot_jdk}
      --with-debug-level=release
      --with-jvm-variants=server
      --with-native-debug-symbols=none
      --with-vendor-bug-url=#{tap.issues_url}
      --with-vendor-name=#{tap.user}
      --with-vendor-url=#{tap.issues_url}
      --with-vendor-version-string=#{tap.user}
      --with-vendor-vm-bug-url=#{tap.issues_url}
      --with-version-build=#{revision}
      --without-version-opt
      --without-version-pre
      --with-freetype=system
      --with-giflib=system
      --with-harfbuzz=system
      --with-lcms=system
      --with-libjpeg=system
      --with-libpng=system
      --with-zlib=system
    ]

    if OS.ohos?
      # OHOS builds a headless JDK with the OHOS SDK clang toolchain,
      # cross-targeting the aarch64 musl triple.
      args += %W[
        --enable-headless-only=yes
        --with-toolchain-type=clang
        --host=aarch64-unknown-linux-ohos
      ]
    end

    ldflags = ["-Wl,-rpath,#{loader_path.gsub("$", "\\$$")}/server"]
    if OS.ohos?
      ldflags = %W[
        -Wl,-rpath,#{loader_path.gsub("$", "\\$$")}
        -Wl,-rpath,#{loader_path.gsub("$", "\\$$")}/server
        -Wl,-rpath,#{loader_path.gsub("$", "\\$$")}/../lib
      ]
    end
    args += if OS.mac?
      ldflags << "-headerpad_max_install_names"

      # Allow unbundling `freetype` on macOS
      inreplace "make/autoconf/lib-freetype.m4", '= "xmacosx"', '= ""'

      %W[
        --enable-dtrace
        --with-freetype-include=#{formula_opt_include("freetype")}
        --with-freetype-lib=#{formula_opt_lib("freetype")}
        --with-sysroot=#{MacOS.sdk_path}
      ]
    else
      %W[
        --with-x=#{HOMEBREW_PREFIX}
        --with-cups=#{HOMEBREW_PREFIX}
        --with-fontconfig=#{HOMEBREW_PREFIX}
        --with-stdc++lib=dynamic
      ]
    end
    args << "--with-extra-ldflags=#{ldflags.join(" ")}"

    system "bash", "configure", *args

    ENV["MAKEFLAGS"] = "JOBS=#{ENV.make_jobs}"
    if OS.ohos?
      buildjdk_lib = buildpath/"build/linux-aarch64-server-release/buildjdk/jdk/lib"
      ENV.prepend_path "LD_LIBRARY_PATH", buildjdk_lib
      ENV.prepend_path "LD_LIBRARY_PATH", buildjdk_lib/"server"
    end
    system "make", "images"

    jdk = libexec
    if OS.mac?
      libexec.install Dir["build/*/images/jdk-bundle/*"].first => "openjdk.jdk"
      jdk /= "openjdk.jdk/Contents/Home"
    else
      libexec.install Dir["build/linux-*-server-release/images/jdk/*"]
    end

    bin.install_symlink Dir[jdk/"bin/*"]
    include.install_symlink Dir[jdk/"include/*.h"]
    include.install_symlink Dir[jdk/"include"/OS.kernel_name.downcase/"*.h"]
    man1.install_symlink Dir[jdk/"man/man1/*"]
  end

  def caveats
    on_macos do
      <<~EOS
        For the system Java wrappers to find this JDK, symlink it with
          sudo ln -sfn #{opt_libexec}/openjdk.jdk /Library/Java/JavaVirtualMachines/openjdk-21.jdk
      EOS
    end
  end

  test do
    (testpath/"HelloWorld.java").write <<~JAVA
      class HelloWorld {
        public static void main(String args[]) {
          System.out.println("Hello, world!");
        }
      }
    JAVA

    system bin/"javac", "HelloWorld.java"

    assert_match "Hello, world!", shell_output("#{bin}/java HelloWorld")
  end
end
