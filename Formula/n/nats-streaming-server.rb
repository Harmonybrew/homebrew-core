class NatsStreamingServer < Formula
  desc "Lightweight cloud messaging system"
  homepage "https://nats.io"
  url "https://github.com/nats-io/nats-streaming-server/archive/refs/tags/v0.25.6.tar.gz"
  sha256 "6f53792784e909870c04441127ca855b6d4cf007ccb93d8884d3278fd23b74cf"
  license "Apache-2.0"
  head "https://github.com/nats-io/nats-streaming-server.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4e7a9e79ab1ef957f9568def3d7986a4520ba220dbb5d9885e2ddbc89fc7c11a"
  end

  deprecate! date: "2026-02-17", because: :repo_archived
  disable! date: "2027-02-17", because: :repo_archived, replacement_formula: "nats-server" # built-in JetStream

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args
  end

  service do
    run opt_bin/"nats-streaming-server"
  end

  test do
    port = free_port
    http_port = free_port
    pid = spawn bin/"nats-streaming-server",
                "--port=#{port}",
                "--http_port=#{http_port}",
                "--pid=#{testpath}/pid",
                "--log=#{testpath}/log"

    begin
      sleep 3
      assert_match "uptime", shell_output("curl localhost:#{http_port}/varz")
      assert_path_exists testpath/"log"
      assert_match version.to_s, (testpath/"log").read
    ensure
      Process.kill "SIGINT", pid
      Process.wait pid
    end
  end
end
