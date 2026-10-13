class Ballerina < Formula
  desc "Programming Language for Network Distributed Applications"
  homepage "https://ballerina.io"
  url "https://dist.ballerina.io/downloads/2201.13.7/ballerina-2201.13.7-swan-lake.zip"
  sha256 "fbe8eed8ae21fc437f05c09ffab6f627d41b85933520dad833a183f8fecc2532"
  license "Apache-2.0"

  # The Downloads and Installation Options pages don't include any version
  # information or download links in the HTML. This information is instead
  # found in page-specific JavaScript files but those use a unique cache-busting
  # hash in the file name. In this scenario, we would have to fetch the page,
  # find the JS file name in the HTML, and fetch the JS file to identify the
  # version. To avoid that setup, we identify the version information from the
  # release notes URL on the Downloads page (though it's a less ideal check).
  livecheck do
    url "https://ballerina.io/downloads/"
    regex(%r{href=.*?release-notes/[^/]*?v?(\d+(?:\.\d+)+)/?["' >]}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "723dde57a1de6b5ea0d6a984ea5a7df48474f8b3c4eef3c71e74460614daeed8"
  end

  depends_on "openjdk"

  deny_network_access!

  def install
    # Remove Windows files
    rm Dir["bin/*.bat"]

    chmod 0755, "bin/bal"

    bin.install "bin/bal"
    libexec.install Dir["*"]
    bin.env_script_all_files libexec/"bin", Language::Java.overridable_java_home_env
  end

  test do
    (testpath/"helloWorld.bal").write <<~EOS
      import ballerina/io;
      public function main() {
        io:println("Hello, World!");
      }
    EOS
    # Harmonybrew: OHOS has no Landlock sandbox, so `deny_network_access!` cannot
    # be enforced there. Run `bal` offline to use the bundled `ballerina/io`
    # instead of pulling it from Central, which would mix download progress into
    # stdout.
    output = if OS.ohos?
      shell_output("#{bin}/bal run --offline helloWorld.bal")
    else
      shell_output("#{bin}/bal run helloWorld.bal")
    end
    assert_equal "Hello, World!", output.chomp
  end
end
