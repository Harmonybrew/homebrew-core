class ApachePolaris < Formula
  desc "Interoperable, open source catalog for Apache Iceberg"
  homepage "https://polaris.apache.org/"
  url "https://github.com/apache/polaris/archive/refs/tags/apache-polaris-1.10.0.tar.gz"
  sha256 "2aa5a11039ee91786805ae72c534cc595ad376e7206d822cecdd9d0f30d94b36"
  license "Apache-2.0"

  livecheck do
    url "https://polaris.apache.org/downloads/"
    regex(%r{href=.*?/releases/v?(\d+(?:\.\d+)+)/?["' >]}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6fa51cf255788c779b554ee27b7a5b4c71b3585bcb81ad947c087ad87edfd55e"
  end

  depends_on "gradle" => :build
  depends_on "openjdk@25" => :build # Quarkus' Gradle build logic needs Java 25 or older
  depends_on "openjdk"

  # TODO: Remove when Polaris' Quarkus Gradle plugin includes the Gradle 9.8 fix.
  # https://github.com/quarkusio/quarkus/pull/57352
  resource "quarkus-gradle-model" do
    url "https://github.com/quarkusio/quarkus/archive/refs/tags/3.40.2.1.tar.gz"
    sha256 "8325c4cbdea553728322ce1bfa028cdb5435bef1866e2ad6f51ba1325dca925e"

    livecheck do
      url "https://raw.githubusercontent.com/apache/polaris/apache-polaris-#{LATEST_VERSION}/gradle/libs.versions.toml"
      regex(/^quarkus\s*=\s*["']v?(\d+(?:\.\d+)+)["']/i)
    end

    # Fix Gradle 9.8 dependency resolution
    patch do
      url "https://github.com/quarkusio/quarkus/commit/15ec257102a5dc69ef055118006b99a97a7cf16c.patch?full_index=1"
      sha256 "d9dacd8a9b4dc5570c08578dd054e5b1a099cfcb3a1d3071e34df959e28acf45"
      type :unofficial
      resolves "https://github.com/quarkusio/quarkus/pull/57352"
    end
  end

  allow_network_access! [:build, :test]

  def install
    ENV.delete "CI" # work around Gradle stalling on macOS CI runners

    maven_repo = "-Dmaven.repo.local=#{buildpath}/maven-repository"
    quarkus_gradle_model = resource("quarkus-gradle-model")
    quarkus_gradle_model.stage do
      with_env(JAVA_HOME: Language::Java.java_home("25")) do
        system "gradle", "-p", "devtools/gradle", ":gradle-model:publishToMavenLocal",
                         "-Pversion=#{quarkus_gradle_model.version}", maven_repo, "--no-daemon", "--no-scan"
      end
    end

    # Resolve the Quarkus Gradle plugin with the patched model
    inreplace "settings.gradle.kts", /^val isCI =/, <<~KOTLIN.chomp
      pluginManagement {
        repositories {
          mavenLocal()
          gradlePluginPortal()
        }
      }

      val isCI =
    KOTLIN

    system "gradle", "assemble", maven_repo, "--no-daemon"

    mkdir "build" do
      system "tar", "xzf", "../runtime/distribution/build/distributions/polaris-bin-#{version}.tgz", "--strip-components", "1"
      libexec.install "admin", "bin", "server"
    end

    java_env = Language::Java.overridable_java_home_env
    %w[admin server].each do |script|
      (bin/"polaris-#{script}").write_env_script libexec/"bin"/script, java_env
    end
  end

  service do
    run [opt_bin/"polaris-server"]
    keep_alive true
    error_log_path var/"log/polaris.log"
    log_path var/"log/polaris.log"
  end

  test do
    ENV["QUARKUS_LOG_FILE_PATH"] = (testpath/"polaris.log").to_s
    port = free_port
    ENV["QUARKUS_HTTP_PORT"] = free_port.to_s
    ENV["QUARKUS_MANAGEMENT_PORT"] = port.to_s
    pid = spawn bin/"polaris-server"

    output = shell_output("curl -s --retry 5 --retry-connrefused localhost:#{port}/q/health")
    assert_match "UP", output
  ensure
    Process.kill("TERM", pid)
    Process.wait(pid)
  end
end
