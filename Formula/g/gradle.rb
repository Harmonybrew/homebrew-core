class Gradle < Formula
  desc "Open-source build automation tool based on the Groovy and Kotlin DSL"
  homepage "https://www.gradle.org/"
  url "https://services.gradle.org/distributions/gradle-9.8.2-all.zip"
  sha256 "a1bb7e9651ef09e4cd9a62d471564e0ee23b5757e5f21fd7358d7cfc21018fdf"
  license "Apache-2.0"
  revision 2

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
