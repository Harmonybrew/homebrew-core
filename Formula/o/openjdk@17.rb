class OpenjdkAT17 < Formula
  desc "Development kit for the Java programming language"
  homepage "https://openjdk.org/"
  url "https://github.com/openjdk/jdk17u/archive/refs/tags/jdk-17.0.21.1-ga.tar.gz"
  sha256 "e25ed894ac1c20173e52435d56bc3d44030e7a468a9fd12d184a097e3ebde752"
  license "GPL-2.0-only" => { with: "Classpath-exception-2.0" }
  compatibility_version 1
  revision 1

  livecheck do
    url :stable
    regex(/^jdk[._-]v?(17(?:\.\d+)*)-ga$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "67e830f95f2ac8062fadee71bf43f9f1dedd0ac7e8a0553d92120e8f6dc69450"
  end

  keg_only :versioned_formula

  deprecate! date: "2027-09-30", because: :unmaintained
  disable! date: "2029-09-30", because: :unmaintained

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
        url "https://download.java.net/java/GA/jdk17.0.2/dfd4a8d0985749f896bed50d7138ee7f/8/GPL/openjdk-17.0.2_macos-aarch64_bin.tar.gz"
        sha256 "602d7de72526368bb3f80d95c4427696ea639d2e0cc40455f53ff0bbb18c27c8"
      end
      on_intel do
        url "https://download.java.net/java/GA/jdk17.0.2/dfd4a8d0985749f896bed50d7138ee7f/8/GPL/openjdk-17.0.2_macos-x64_bin.tar.gz"
        sha256 "b85c4aaf7b141825ad3a0ea34b965e45c15d5963677e9b27235aa05f65c6df06"
      end
    end
    on_linux do
      on_arm do
        if OS.ohos?
          # From BellSoft: OHOS/musl is not compatible with the glibc boot JDK.
          url "https://download.bell-sw.com/java/17.0.18+10/bellsoft-jdk17.0.18+10-linux-aarch64-musl.tar.gz"
          sha256 "ed7251cd91a979ed5bb6c6beff3c4fc458eb0efd85c8cf71ec64fb783f15fb38"
        else
          url "https://download.java.net/java/GA/jdk17.0.2/dfd4a8d0985749f896bed50d7138ee7f/8/GPL/openjdk-17.0.2_linux-aarch64_bin.tar.gz"
          sha256 "13bfd976acf8803f862e82c7113fb0e9311ca5458b1decaef8a09ffd91119fa4"
        end
      end
      on_intel do
        url "https://download.java.net/java/GA/jdk17.0.2/dfd4a8d0985749f896bed50d7138ee7f/8/GPL/openjdk-17.0.2_linux-x64_bin.tar.gz"
        sha256 "0022753d0cceecacdd3a795dd4cea2bd7ffdf9dc06e22ffd1be98411742fbb44"
      end
    end
  end

  if OS.ohos?
    # OHOS support: adapt the JDK build to the OHOS/musl toolchain.
    patch do
      file "Patches/openjdk@17/0001-platform-ohos.patch"
    end

    patch do
      file "Patches/openjdk@17/0002-hotspot-ohos.patch"
    end

    patch do
      file "Patches/openjdk@17/0003-jdk-ohos.patch"
    end

    # The OHOS musl linker ignores a bare RTLD_GLOBAL at dlopen time: a library
    # only lands in the global symbol scope if it carries DF_1_GLOBAL itself
    # (-Wl,-z,global). The launcher dlopens libjvm.so with RTLD_GLOBAL, so mark
    # it to keep the JVM's symbols visible to native libraries dlopened later,
    # as they are on Linux.
    patch do
      file "Patches/openjdk@17/0004-mark-libjvm-global.patch"
    end

    # Same rule for the AWT toolkit library: libawt.so dlopens
    # libawt_headless.so with RTLD_GLOBAL, and libfontmanager.so carries no
    # DT_NEEDED entry for it (JDK-8196516), relying on that global scope to
    # resolve AWTFreeFont. Without DF_1_GLOBAL the toolkit library stays
    # invisible and headless AWT fails to initialize.
    patch do
      file "Patches/openjdk@17/0005-mark-libawt-headless-global.patch"
    end
  end

  def install
    boot_jdk = buildpath/"boot-jdk"
    resource("boot-jdk").stage boot_jdk
    boot_jdk /= "Contents/Home" if OS.mac?
    java_options = ENV.delete("_JAVA_OPTIONS")

    # For boot-jdk; OHOS needs the Homebrew prefix's native libraries on the loader path.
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
          sudo ln -sfn #{opt_libexec}/openjdk.jdk /Library/Java/JavaVirtualMachines/openjdk-17.jdk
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
