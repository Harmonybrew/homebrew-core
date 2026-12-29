class Nextflow < Formula
  desc "Reproducible scientific workflows"
  homepage "https://nextflow.io"
  url "https://github.com/nextflow-io/nextflow/archive/refs/tags/v26.10.9.tar.gz"
  sha256 "c178286d03af4d7433d80acecc1d3515d25efe1e9b2591d11c5dae46d375a4ef"
  license "Apache-2.0"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "cb04de12842031fb88dc28f303e0b650a5af1874f81a1de9bbd0028168b005d9"
  end

  depends_on "gradle" => :build
  # TODO: Switch back to `openjdk` once Nextflow supports JDK 27: 26.04.6 documents
  # "Java 17 (or later, up to 26)" and fails with "Unsupported class file major version 71".
  # https://www.nextflow.io/docs/latest/install.html#requirements
  depends_on "openjdk@21" => :build if OS.ohos?
  depends_on "openjdk@25"

  def install
    ENV["BUILD_PACK"] = "1"

    if OS.ohos?
      # Upstream relies on Gradle finding a system JDK from /usr/lib/jvm.
      # Harmonybrew's CI has no system JDK, and Homebrew's openjdk@21/openjdk@25
      # are keg-only, so point Gradle at both: Nextflow itself needs JDK 25
      # while its Groovy plugins request a JDK 21 toolchain.
      java_home = formula_opt_libexec("openjdk@25")
      java_paths = [java_home, formula_opt_libexec("openjdk@21")]
      ENV["JAVA_HOME"] = java_home
      system "gradle", "pack", "--no-daemon", "-x", "test",
             "-Dorg.gradle.java.installations.paths=#{java_paths.join(",")}"
    else
      system "gradle", "pack", "--no-daemon", "-x", "test"
    end
    libexec.install "build/releases/nextflow-#{version}-dist" => "nextflow"

    (bin/"nextflow").write_env_script libexec/"nextflow", Language::Java.overridable_java_home_env("25")
  end

  test do
    (testpath/"hello.nf").write <<~NF
      process hello {
        publishDir "results", mode: "copy"

        output:
        path "hello.txt"

        script:
        """
        echo 'Hello!' > hello.txt
        """
      }
      workflow {
        hello()
      }
    NF

    system bin/"nextflow", "run", "hello.nf"

    assert_path_exists testpath/"results/hello.txt"
    assert_match "Hello!", (testpath/"results/hello.txt").read
  end
end
