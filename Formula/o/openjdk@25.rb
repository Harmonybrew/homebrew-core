class OpenjdkAT25 < Formula
  desc "Development kit for the Java programming language"
  homepage "https://openjdk.org/"
  url "https://github.com/openjdk/jdk25u/archive/refs/tags/jdk-25.0.5.1-ga.tar.gz"
  sha256 "b4a28f325bc5f38f87c13489a5825613bba78a0e55ebe4202a993e982c62922e"
  license "GPL-2.0-only" => { with: "Classpath-exception-2.0" }
  compatibility_version 1

  livecheck do
    url :stable
    regex(/^jdk[._-]v?(25(?:\.\d+)*)-ga$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b32b3dec7ce2a89555057a4c1767b804afd993c4f3d7f70b97ebe618d028c306"
  end

  keg_only :versioned_formula

  deprecate! date: "2030-09-30", because: :unmaintained
  disable! date: "2033-09-30", because: :unmaintained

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
        url "https://download.java.net/java/GA/jdk25.0.2/b1e0dfa218384cb9959bdcb897162d4e/10/GPL/openjdk-25.0.2_macos-aarch64_bin.tar.gz"
        sha256 "7581b0d1752cd5acbf39e286c03f07b6cd6c205b562eb2fe753ff0253cf4c1bf"
      end
      on_intel do
        url "https://download.java.net/java/GA/jdk25.0.2/b1e0dfa218384cb9959bdcb897162d4e/10/GPL/openjdk-25.0.2_macos-x64_bin.tar.gz"
        sha256 "4ec2f4bc47b057fdf9cda07af27fae8f3605e90fa963d4240d63baeb46ede460"
      end
    end
    on_linux do
      on_arm do
        if OS.ohos?
          # From BellSoft
          url "https://download.bell-sw.com/java/25.0.3+11/bellsoft-jdk25.0.3+11-linux-aarch64-musl.tar.gz"
          sha256 "7f00976d3ee57be1021a4fa94101ff598f6a4367f330080723301fa71faf2645"
        else
          url "https://download.java.net/java/GA/jdk25.0.2/b1e0dfa218384cb9959bdcb897162d4e/10/GPL/openjdk-25.0.2_linux-aarch64_bin.tar.gz"
          sha256 "671208d205e70c9805da45a483f670d49dd64654990a7b7223ccffb2abb070dd"
        end
      end
      on_intel do
        url "https://download.java.net/java/GA/jdk25.0.2/b1e0dfa218384cb9959bdcb897162d4e/10/GPL/openjdk-25.0.2_linux-x64_bin.tar.gz"
        sha256 "555ce0821e4fe175ea50d54518cd6fbece9663c1998de529bc6ce429534457df"
      end
    end
  end

  if OS.ohos?
    # OHOS support patch (musl/OHOS configure and build fixes).
    patch do
      file "Patches/openjdk@25/0001-platform-ohos.patch"
    end

    patch do
      file "Patches/openjdk@25/0002-hotspot-ohos.patch"
    end

    patch do
      file "Patches/openjdk@25/0003-jdk-ohos.patch"
    end

    # The OHOS musl linker ignores a bare RTLD_GLOBAL at dlopen time: a library
    # only lands in the global symbol scope if it carries DF_1_GLOBAL itself
    # (-Wl,-z,global). The launcher dlopens libjvm.so with RTLD_GLOBAL, so mark
    # it to keep the JVM's symbols visible to native libraries dlopened later,
    # as they are on Linux.
    patch do
      file "Patches/openjdk@25/0004-mark-libjvm-global.patch"
    end

    # Same rule for the AWT toolkit library: libawt.so dlopens
    # libawt_headless.so with RTLD_GLOBAL, and libfontmanager.so carries no
    # DT_NEEDED entry for it (JDK-8196516), relying on that global scope to
    # resolve AWTFreeFont. Without DF_1_GLOBAL the toolkit library stays
    # invisible and headless AWT fails to initialize.
    patch do
      file "Patches/openjdk@25/0005-mark-libawt-headless-global.patch"
    end
  end

  def install
    boot_jdk = buildpath/"boot-jdk"
    resource("boot-jdk").stage boot_jdk
    boot_jdk /= "Contents/Home" if OS.mac?
    java_options = ENV.delete("_JAVA_OPTIONS")

    if OS.ohos?
      # The OHOS boot JDK resolves its native libraries from HOMEBREW_PREFIX/lib.
      # For boot-jdk
      ENV.prepend_path "LD_LIBRARY_PATH", "#{HOMEBREW_PREFIX}/lib"
    end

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
      # OHOS builds are headless and use the OHOS SDK's clang against musl.
      args += %W[
        --enable-headless-only=yes
        --with-toolchain-type=clang
        --host=aarch64-unknown-linux-ohos
      ]
    end

    ldflags = %W[
      -Wl,-rpath,#{loader_path.gsub("$", "\\$$")}
      -Wl,-rpath,#{loader_path.gsub("$", "\\$$")}/server
    ]
    if OS.ohos?
      ldflags << "-Wl,-rpath,#{loader_path.gsub("$", "\\$$")}/../lib"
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
          sudo ln -sfn #{opt_libexec}/openjdk.jdk /Library/Java/JavaVirtualMachines/openjdk-25.jdk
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
