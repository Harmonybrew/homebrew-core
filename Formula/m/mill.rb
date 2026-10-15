class Mill < Formula
  desc "Fast, scalable JVM build tool"
  homepage "https://mill-build.org/"
  url "https://search.maven.org/remotecontent?filepath=com/lihaoyi/mill-dist/1.3.0/mill-dist-1.3.0.exe"
  sha256 "514dff145b0ce1b44b5039bca51c76480a435ce3802a83c919d7781d77b0d34a"
  license "MIT"
  revision 1

  livecheck do
    url "https://search.maven.org/remotecontent?filepath=com/lihaoyi/mill-dist/maven-metadata.xml"
    regex(%r{<version>v?(\d+(?:\.\d+)+)</version>}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6bb7dc3470dabdee96329c56cf474467904d9107d6f8eb4df3af53f8a6dc2ec2"
  end

  depends_on "openjdk"

  def install
    libexec.install Dir["*"].shift => "mill"
    chmod 0555, libexec/"mill"
    if OS.ohos?
      # OpenHarmony: both the launcher and the daemon JVMs must see os.name=Linux,
      # because coursier's shaded directories library rejects the platform os.name
      # during class initialization. The daemon must also run on the system JVM:
      # coursier-managed musl JVM downloads lack the code signature that
      # OpenHarmony requires to execute a binary.
      (bin/"mill").write <<~SH
        #!/bin/sh
        JAVA_HOME="${JAVA_HOME:-#{Formula["openjdk"].opt_prefix}/libexec}"
        export JAVA_HOME
        JAVA_OPTS="-Dos.name=Linux${JAVA_OPTS:+ $JAVA_OPTS}"
        export JAVA_OPTS
        # Seed mill config in the working directory (mill's workspace root) so
        # the forked daemon uses the system JVM with a Linux os.name; never
        # overwrite user-provided config files.
        if [ ! -f .config/mill-jvm-version ]; then
          mkdir -p .config 2>/dev/null && printf 'system\\n' > .config/mill-jvm-version 2>/dev/null
        fi
        if [ ! -f .config/mill-jvm-opts ]; then
          mkdir -p .config 2>/dev/null && printf '%s\\n' '-Dos.name=Linux' > .config/mill-jvm-opts 2>/dev/null
        fi
        exec "#{libexec}/mill" "$@"
      SH
      chmod 0555, bin/"mill"
    else
      (bin/"mill").write_env_script libexec/"mill", Language::Java.overridable_java_home_env
    end
  end

  test do
    (testpath/"build.sc").write <<~SCALA
      import mill._
      import mill.scalalib._
      object foo extends ScalaModule {
        def scalaVersion = "2.13.11"
      }
    SCALA
    output = shell_output("#{bin}/mill resolve __.compile 2>&1")
    assert_match "SUCCESS", output
  end
end
