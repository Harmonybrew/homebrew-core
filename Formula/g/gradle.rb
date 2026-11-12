class Gradle < Formula
  desc "Open-source build automation tool based on the Groovy and Kotlin DSL"
  homepage "https://www.gradle.org/"
  url "https://services.gradle.org/distributions/gradle-9.9.1-all.zip"
  sha256 "f20c816177c0ff192881874852260771b462903aef3e794b0dac4759d1fda284"
  license "Apache-2.0"

  livecheck do
    url "https://gradle.org/releases/"
    regex(/href=.*?gradle[._-]v?(\d+(?:\.\d+)+)-all\.(?:zip|t)/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e12ee22922821d78eb51cbf0d8ac8ad5d0f89f80b8527fe3373ffa55f9d3f14c"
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
