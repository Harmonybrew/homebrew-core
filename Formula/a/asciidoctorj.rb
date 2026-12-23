class Asciidoctorj < Formula
  desc "Java wrapper and bindings for Asciidoctor"
  homepage "https://github.com/asciidoctor/asciidoctorj"
  url "https://search.maven.org/remotecontent?filepath=org/asciidoctor/asciidoctorj/3.1.0/asciidoctorj-3.1.0-bin.zip"
  sha256 "d9d654a18060c556afff4cd56cd3d199e6668c862e6d30b48d382a6be87f0fc3"
  license "Apache-2.0"

  livecheck do
    url "https://search.maven.org/remotecontent?filepath=org/asciidoctor/asciidoctorj/maven-metadata.xml"
    regex(%r{<version>v?(\d+(?:\.\d+)+)</version>}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0770a01b16a0d73e771798b1c79d03afcab0a97eab7368dcd6739d4629806497"
  end

  depends_on "openjdk"

  deny_network_access!

  if OS.ohos?
    # OpenHarmony: the vendored libjffi-1.2.so inside the jruby jar is
    # unsigned (cannot be dlopen'd) and jffi's OS detection does not
    # recognize the platform's os.name. We build a self-contained
    # (statically linked) signed stub locally and load it via
    # jffi.boot.library.path; the os.name override is required for jffi
    # to take the Linux code paths.
    depends_on "libffi" => :build

    resource "jffi" do
      url "https://github.com/jnr/jffi/archive/refs/tags/jffi-1.3.13.tar.gz"
      sha256 "299a1656b7ca35593623160f5bca988ea773c49480eb33d495256f46ccfc655d"
    end
  end

  def install
    rm_r(Dir["bin/*.bat"]) # Remove Windows files.

    if OS.ohos?
      resource("jffi").stage do
        # Generate Version.java: upstream creates it at build time via the
        # version.xml Ant task, so it is absent from the source tarball.
        # Values match jffi 1.3.13 (MAJOR.MINOR.MICRO = 1.2.8).
        # NOTE: use a relative path — buildpath points at the main source tree
        # even inside a resource stage block; cwd is the jffi stage root
        # (same base as the Dir.glob calls below).
        Pathname("src/main/java/com/kenai/jffi/Version.java").write <<~JAVA
          package com.kenai.jffi;
          import java.lang.annotation.Native;
          public final class Version {
              private Version() {}
              @Native
              public static final int MAJOR = 1;
              @Native
              public static final int MINOR = 2;
              @Native
              public static final int MICRO = 8;
          }
        JAVA
        # Generate the JNI headers from the Java sources.
        system "javac", "-d", "classes", "-h", "jni-headers",
               *Dir.glob("src/main/java/com/kenai/jffi/*.java"),
               *Dir.glob("src/main/java/com/kenai/jffi/internal/*.java")
        # cc -o build/*.o does not create the output directory (javac does).
        mkdir_p "build"
        # Compile the native stub with the OHOS toolchain (auto code-signed).
        # JDK/libffi headers come from superenv's -isystem$PREFIX/include;
        # only the local dirs need explicit -I.
        objs = Dir.glob("jni/jffi/*.c").map do |src|
          obj = "build/#{File.basename(src, ".c")}.o"
          system ENV.cc, "-c", src, "-o", obj, "-O2", "-fPIC",
                 "-fno-omit-frame-pointer", "-fno-strict-aliasing", "-DNDEBUG",
                 "-pthread", "-D_REENTRANT", "-D_LARGEFILE64_SOURCE", "-D_GNU_SOURCE",
                 "-Ijni/jffi", "-Ijni-headers"
          obj
        end
        # Statically link libffi so the stub is self-contained (musl has no
        # ldconfig; a dynamic libffi.so would not resolve at System.load time).
        # Install into native/ (not lib/): installing into lib/ first would
        # make the later libexec.install nest the upstream jars into lib/lib/.
        system ENV.cc, "-shared", "-o", "libjffi-1.2.so", *objs,
               formula_opt_lib("libffi")/"libffi.a", "-Wl,-soname,libjffi-1.2.so"
        (libexec/"native").install "libjffi-1.2.so"
        # OpenHarmony: this stub statically links the `libffi` formula's
        # library, which the licenses bundled in the upstream jars do not cover.
        cp formula_opt_prefix("libffi")/"LICENSE", libexec/"native/LICENSE.libffi"
      end
    end

    libexec.install Dir["*"]
    # JDK 27 removed `-Xverify:none` (JDK-8382727) and refuses to start with it.
    # Remove: https://github.com/asciidoctor/asciidoctorj/issues/1034
    inreplace libexec/"bin/asciidoctorj", '"-Xverify:none" ', ""
    if OS.ohos?
      # OpenHarmony: jffi's platform detection does not recognise the
      # platform's os.name, and the stub built above has to be loaded
      # explicitly.
      (bin/"asciidoctorj").write_env_script libexec/"bin/asciidoctorj",
                                            JAVA_HOME: formula_opt_prefix("openjdk"),
                                            JAVA_OPTS: "-Dos.name=Linux -Djffi.boot.library.path=#{libexec}/native"
    else
      (bin/"asciidoctorj").write_env_script libexec/"bin/asciidoctorj", JAVA_HOME: formula_opt_prefix("openjdk")
    end
  end

  test do
    (testpath/"test.adoc").write <<~ASCIIDOC
      = AsciiDoc is Writing Zen
      Random J. Author <rjauthor@example.com>
      :icons: font

      Hello, World!

      == Syntax Highlighting

      Python source.

      [source, python]
      ----
      import something
      ----

      List

      - one
      - two
      - three
    ASCIIDOC
    system bin/"asciidoctorj", "-b", "html5", "-o", "test.html", "test.adoc"
    assert_match "<h1>AsciiDoc is Writing Zen</h1>", File.read("test.html")
    system bin/"asciidoctorj", "-r", "asciidoctor-pdf", "-b", "pdf", "-o", "test.pdf", "test.adoc"
    assert_match "/Title (AsciiDoc is Writing Zen)", File.read("test.pdf", mode: "rb")
  end
end
