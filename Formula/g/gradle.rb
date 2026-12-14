class Gradle < Formula
  desc "Open-source build automation tool based on the Groovy and Kotlin DSL"
  homepage "https://www.gradle.org/"
  url "https://services.gradle.org/distributions/gradle-9.9.4-all.zip"
  sha256 "69da9326e9172e435e986b750a438985ebd0b5ba2b908150f4e04b3be18f15d1"
  license "Apache-2.0"

  livecheck do
    url "https://gradle.org/releases/"
    regex(/href=.*?gradle[._-]v?(\d+(?:\.\d+)+)-all\.(?:zip|t)/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "404137824200dca24e92529ba7be7c2c107a769fda3b6d3efe71205757a1b585"
  end

  # OHOS ships toybox xargs; Gradle launchers need GNU xargs
  depends_on "findutils" if OS.ohos?
  depends_on "gradle-completion"
  depends_on "openjdk"

  allow_network_access! :test

  def install
    rm(Dir["bin/*.bat"])
    libexec.install %w[bin lib src] # excluding 300MB+ of docs

    env = Language::Java.overridable_java_home_env
    if OS.ohos?
      # The Gradle launcher parses JVM options with xargs; toybox keeps the
      # quotes and java then sees "-Xmx64m" as the main class.
      env["PATH"] = "#{formula_opt_bin("findutils")}:$PATH"
    end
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
