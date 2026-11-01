class GradleAT8 < Formula
  desc "Open-source build automation tool based on the Groovy and Kotlin DSL"
  homepage "https://www.gradle.org/"
  url "https://services.gradle.org/distributions/gradle-8.14.6-all.zip"
  sha256 "24fc39aedd1b68c3de8e4d46a0277c9b42d9ccdb172231a634fad54a3693e50a"
  license "Apache-2.0"

  livecheck do
    url "https://gradle.org/releases/"
    regex(/href=.*?gradle[._-]v?(8(?:\.\d+)+)-all\.(?:zip|t)/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5f0d465a8d7758b94b3eac6dc6d35fc86ecd627235778768235f1daa1ab6b692"
  end

  keg_only :versioned_formula

  # https://github.com/gradle/gradle/blob/master/platforms/documentation/docs/src/docs/userguide/releases/compatibility.adoc
  depends_on "openjdk@21"

  def install
    rm(Dir["bin/*.bat"])
    libexec.install %w[bin docs lib src]

    # OHOS toybox xargs does not strip the nested quotes in upstream's
    # DEFAULT_JVM_OPTS, so write a single unquoted assignment instead.
    if OS.ohos?
      inreplace libexec/"bin/gradle" do |s|
        s.gsub!(/^DEFAULT_JVM_OPTS=.*$/,
                'DEFAULT_JVM_OPTS="-Xmx64m -Xms64m ' \
                "-javaagent:$APP_HOME/lib/agents/gradle-instrumentation-agent-#{version}.jar\"")
      end
    end

    env = Language::Java.overridable_java_home_env("21")
    (bin/"gradle").write_env_script libexec/"bin/gradle", env
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/gradle --version")

    (testpath/"settings.gradle").write ""
    (testpath/"build.gradle").write <<~GRADLE
      println "gradle works!"
    GRADLE
    gradle_output = shell_output("#{bin}/gradle build --no-daemon")
    assert_includes gradle_output, "gradle works!"
  end
end
