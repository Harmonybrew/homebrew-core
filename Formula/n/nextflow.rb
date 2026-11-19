class Nextflow < Formula
  desc "Reproducible scientific workflows"
  homepage "https://nextflow.io"
  url "https://github.com/nextflow-io/nextflow/archive/refs/tags/v26.10.6.tar.gz"
  sha256 "71f65630dd3d6f205724956ec8d86cfc34fa42ee6b82ffe56980b2488631cb17"
  license "Apache-2.0"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "bbf3abc55d74c8bf2e154e82910e7eb9dee65596e762638d97db14966889324a"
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
