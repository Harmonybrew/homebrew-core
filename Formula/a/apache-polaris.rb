class ApachePolaris < Formula
  desc "Interoperable, open source catalog for Apache Iceberg"
  homepage "https://polaris.apache.org/"
  url "https://github.com/apache/polaris/archive/refs/tags/apache-polaris-1.9.0.tar.gz"
  sha256 "272cca5ea964339a48fc9cf2e6d5548107ce2160e26bc048695020fe39706089"
  license "Apache-2.0"

  livecheck do
    url "https://polaris.apache.org/downloads/"
    regex(%r{href=.*?/releases/v?(\d+(?:\.\d+)+)/?["' >]}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f669c93f51822239815ceb1f4be1fb10f44342e6e2c0fc267a126b93d6deb373"
  end

  depends_on "gradle" => :build
  depends_on "openjdk"

  allow_network_access! [:build, :test]

  def install
    ENV.delete "CI" # work around Gradle stalling on macOS CI runners

    # TODO: Remove once the distribution includes the conditional Amazon transport dependency.
    # https://github.com/apache/polaris/issues/5681
    inreplace "runtime/common/build.gradle.kts",
              'implementation("io.quarkiverse.amazonservices:quarkus-amazon-rds")',
              'implementation("io.quarkiverse.amazonservices:quarkus-amazon-rds")' \
              "\n  " \
              'implementation("io.quarkiverse.amazonservices:quarkus-amazon-apache5-client-internal")'

    system "gradle", "assemble", "--no-daemon"

    mkdir "build" do
      system "tar", "xzf", "../runtime/distribution/build/distributions/polaris-bin-#{version}.tgz", "--strip-components", "1"
      libexec.install "admin", "bin", "server"
    end

    java_env = Language::Java.overridable_java_home_env
    %w[admin server].each do |script|
      (bin/"polaris-#{script}").write_env_script libexec/"bin"/script, java_env
    end
  end

  service do
    run [opt_bin/"polaris-server"]
    keep_alive true
    error_log_path var/"log/polaris.log"
    log_path var/"log/polaris.log"
  end

  test do
    ENV["QUARKUS_LOG_FILE_PATH"] = (testpath/"polaris.log").to_s
    port = free_port
    ENV["QUARKUS_HTTP_PORT"] = free_port.to_s
    ENV["QUARKUS_MANAGEMENT_PORT"] = port.to_s
    pid = spawn bin/"polaris-server"

    output = shell_output("curl -s --retry 5 --retry-connrefused localhost:#{port}/q/health")
    assert_match "UP", output
  ensure
    Process.kill("TERM", pid)
    Process.wait(pid)
  end
end
