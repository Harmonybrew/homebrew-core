class Gradle < Formula
  desc "Open-source build automation tool based on the Groovy and Kotlin DSL"
  homepage "https://www.gradle.org/"
  url "https://services.gradle.org/distributions/gradle-9.8.2-all.zip"
  sha256 "a1bb7e9651ef09e4cd9a62d471564e0ee23b5757e5f21fd7358d7cfc21018fdf"
  license "Apache-2.0"

  livecheck do
    url "https://gradle.org/releases/"
    regex(/href=.*?gradle[._-]v?(\d+(?:\.\d+)+)-all\.(?:zip|t)/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "35decd7e8449cf5a2044c8c0cf9c2e5c29a56dabe8c77f364b9b7040bf5cad3f"
  end

  depends_on "gradle-completion"
  depends_on "openjdk"

  allow_network_access! :test

  def install
    rm(Dir["bin/*.bat"])
    libexec.install %w[bin lib src] # excluding 300MB+ of docs

    # Fix compatibility with reduced environment (e.g., BusyBox/ToyBox xargs).
    # Upstream Gradle uses nested single/double quotes in DEFAULT_JVM_OPTS,
    # which fails to strip internal quotes correctly during downstream `xargs -n1`
    # pipe execution on this system, leading to java.lang.ClassNotFoundException.
    # Flattening the nested quotes to standard double quotes safe-resolves this.
    if OS.ohos?
      inreplace libexec/"bin/gradle" do |s|
        s.gsub! "DEFAULT_JVM_OPTS='\"-Xmx64m\" \"-Xms64m\"'\" \\\"-javaagent:$APP_HOME/lib/agents/gradle-instrumentation-agent-#{version}.jar\\\"\"",
                "DEFAULT_JVM_OPTS=\"-Xmx64m -Xms64m -javaagent:$APP_HOME/lib/agents/gradle-instrumentation-agent-#{version}.jar\""
      end
    end

    env = Language::Java.overridable_java_home_env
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
