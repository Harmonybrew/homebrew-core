class Benchi < Formula
  desc "Benchmarking tool for data pipelines"
  homepage "https://github.com/ConduitIO/benchi"
  url "https://github.com/ConduitIO/benchi/archive/refs/tags/v0.4.1.tar.gz"
  sha256 "c97fc9f2e2fac7be61e9e9c2282e7ee1c9a5da78c3d6c10e40c472b1e79168ab"
  license "Apache-2.0"
  head "https://github.com/ConduitIO/benchi.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "23be1b8ba2aa6280ca08e438ca280a9f632d60647987042c164cdc49b4bac382"
  end

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args(ldflags: "-X main.version=#{version}"), "./cmd/benchi"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/benchi -v")

    ENV["DOCKER_HOST"] = "unix://#{testpath}/invalid.sock"

    test_config = testpath/"bench.yml"
    test_config.write <<~YAML
      name: test-benchmark
      iterations: 1
      pipeline:
        source:
          type: generator
          config:
            records: 1
        processors: []
        destination:
          type: noop
    YAML

    cmd = "#{bin}/benchi -config #{test_config} -out #{testpath} 2>&1"
    output = if OS.mac?
      shell_output(cmd, 1)
    else
      require "pty"
      r, _w, pid = PTY.spawn(cmd)
      Process.wait(pid)
      r.read_nonblock(1024)
    end
    assert_match "Cannot connect to the Docker daemon", output
  end
end
