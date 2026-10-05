class Coursier < Formula
  desc "Pure Scala Artifact Fetching"
  homepage "https://get-coursier.io/"
  url "https://github.com/coursier/coursier/releases/download/v2.1.24/coursier.jar"
  sha256 "8c724dc204534353ea8263ba0af624979658f7ab62395f35b04f03ce5714f330"
  license "Apache-2.0"

  # Upstream creates releases that use a stable tag (e.g., `v1.2.3`) but are
  # labeled as "pre-release" on GitHub before the version is released, so it's
  # necessary to use the `GithubLatest` strategy.
  livecheck do
    url :stable
    strategy :github_latest
  end

  # Harmonybrew must not autobump past 2.1.24: coursier 2.1.25's released
  # artifacts are built against an unpublished cats version, so every resolution
  # command (`fetch`, `resolve`, `launch`, `search`, ...) fails during argument
  # parsing (upstream bug coursier#3865; Homebrew's bump
  # Homebrew/homebrew-core#311841 is still blocked). Keep the pin OHOS-only so
  # upstream's autobump behaviour is preserved on other platforms.
  # ref: https://github.com/Homebrew/homebrew-core/pull/311841
  no_autobump! because: "upstream issue" if OS.ohos?

  bottle do
    rebuild 2
    sha256 cellar: :any_skip_relocation, arm64_ohos: "835c811685417534107d2c5cc5ad2302c37a5906a0e4ae666e9b87e72a0ad6f7"
  end

  depends_on "openjdk"

  def install
    (libexec/"bin").install "coursier.jar"
    chmod 0755, libexec/"bin/coursier.jar"
    (bin/"coursier").write_env_script libexec/"bin/coursier.jar", Language::Java.overridable_java_home_env

    generate_completions_from_executable("bash", bin/"coursier", "completions", shells: [:bash, :zsh])
  end

  test do
    system bin/"coursier", "list"
    assert_match "scalafix", shell_output("#{bin}/coursier search scalafix")
  end
end
