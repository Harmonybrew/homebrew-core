class Clair < Formula
  desc "Vulnerability Static Analysis for Containers"
  homepage "https://quay.github.io/clair/"
  url "https://github.com/quay/clair/archive/refs/tags/v4.9.0.tar.gz"
  sha256 "5f6e3a197e99488030f59e7bf98b633c17bea917724d46b902f83f98d1c15b33"
  license "Apache-2.0"
  head "https://github.com/quay/clair.git", branch: "main"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5dd067a74fb9a10742332359e5940561bd7449013748c4297ec0b67bdf8b4ef1"
  end

  depends_on "go" => :build

  allow_network_access! :test

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(ldflags: "-X main.Version=#{version}"), "./cmd/clair"
    (etc/"clair").install "config.yaml.sample"
  end

  test do
    http_port = free_port
    db_port = free_port
    (testpath/"config.yaml").write <<~YAML
      ---
      introspection_addr: "localhost:#{free_port}"
      http_listen_addr: "localhost:#{http_port}"
      indexer:
        connstring: "invalid"
      matcher:
        indexer_addr: "localhost:#{http_port}"
        connstring: host=localhost port=#{db_port} user=clair dbname=clair sslmode=disable
      notifier:
        indexer_addr: "localhost:#{http_port}"
        matcher_addr: "localhost:#{http_port}"
        connstring: host=localhost port=#{db_port} user=clair dbname=clair sslmode=disable
    YAML

    # clair 4.9.0 moved to a lazy pgx v5 pool, so pointing at an unreachable
    # but well-formed database no longer fails fast: clair retries forever and
    # the test hangs. A malformed connection string still exercises the indexer
    # initialization error path and exits immediately.
    output = shell_output("#{bin}/clair -conf #{testpath}/config.yaml -mode combo 2>&1", 1)
    assert_match "failed to initialize indexer: failed to parse ConnString", output
  end
end
