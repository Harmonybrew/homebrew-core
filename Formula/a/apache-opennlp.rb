class ApacheOpennlp < Formula
  desc "Machine learning toolkit for processing natural language text"
  homepage "https://opennlp.apache.org/"
  url "https://www.apache.org/dyn/closer.lua?path=opennlp/opennlp-3.0.1/apache-opennlp-3.0.1-bin.tar.gz"
  mirror "https://archive.apache.org/dist/opennlp/opennlp-3.0.1/apache-opennlp-3.0.1-bin.tar.gz"
  sha256 "f2d2dc0f88a447ae006bc8b2225af8cd83a3619602dccc619d99cc2c9f3a2e8c"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d4d478eadeb63e4dd979b1f03d99df8c130ab0da009cb0c7002061aeba8b64a9"
  end

  depends_on "openjdk"

  def install
    # Remove Windows scripts
    rm(Dir["bin/*.bat"])

    libexec.install Dir["*"]
    (bin/"opennlp").write_env_script libexec/"bin/opennlp", JAVA_HOME:    formula_opt_prefix("openjdk"),
                                                            OPENNLP_HOME: libexec
  end

  test do
    output = pipe_output("#{bin}/opennlp SimpleTokenizer", "Hello, friends", 0)
    assert_equal "Hello , friends", output.lines.first.chomp
  end
end
