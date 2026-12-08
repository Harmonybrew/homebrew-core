class Kubie < Formula
  desc "Much more powerful alternative to kubectx and kubens"
  # Original homepage `https://blog.sbstp.ca/introducing-kubie` is down.
  homepage "https://sbstp.ca"
  url "https://github.com/kubie-org/kubie/archive/refs/tags/v0.28.1.tar.gz"
  sha256 "f278c64826cd26fe2731e77afc15799c85c79347d32d62a472d49637c32ed792"
  license "Zlib"
  head "https://github.com/kubie-org/kubie.git", branch: "master"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "42c8947305b116cfd3fc18026d5394b881065792d2ef961f205fd477ccce2c98"
  end

  depends_on "cmake" => :build if OS.ohos?
  depends_on "rust" => :build
  depends_on "kubernetes-cli" => :test

  # The test connects to a local Kubernetes endpoint.
  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Work around superenv breaking aws-lc-sys `-O0` needed to build CPU Jitter RNG
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?

    system "cargo", "install", *std_cargo_args

    generate_completions_from_executable(bin/"kubie", "generate-completion")
  end

  test do
    (testpath/".kube/kubie-test.yaml").write <<~YAML
      apiVersion: v1
      clusters:
      - cluster:
          server: http://0.0.0.0/
        name: kubie-test-cluster
      contexts:
      - context:
          cluster: kubie-test-cluster
          user: kubie-test-user
          namespace: kubie-test-namespace
        name: kubie-test
      current-context: baz
      kind: Config
      preferences: {}
      users:
      - user:
        name: kubie-test-user
    YAML

    assert_match "The connection to the server 0.0.0.0 was refused - did you specify the right host or port?",
      shell_output("#{bin}/kubie exec kubie-test kubie-test-namespace kubectl get pod 2>&1")
  end
end
