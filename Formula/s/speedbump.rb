class Speedbump < Formula
  desc "TCP proxy for simulating variable, yet predictable network latency"
  homepage "https://github.com/kffl/speedbump"
  url "https://github.com/kffl/speedbump/archive/refs/tags/v1.1.0.tar.gz"
  sha256 "ab685094e2e78818921adc8705ab01c8d26719d11313e99b9638b84ebae38194"
  license "Apache-2.0"
  head "https://github.com/kffl/speedbump.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "fb4133f9fa26887757dcdf7298db1eb0c55c163aedcb5dcbda370ec34e6dae14"
  end

  depends_on "go" => :build

  allow_network_access! :test

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args
  end

  test do
    require "pty"
    port = free_port

    r, _, pid = PTY.spawn("#{bin}/speedbump --latency=100ms --port=#{port} localhost:80")
    assert_match "[INFO]  Started speedbump: port=#{port} dest=127.0.0.1:80", r.readline

    assert_match version.to_s, shell_output("#{bin}/speedbump --version 2>&1")
  ensure
    Process.kill("TERM", pid)
  end
end
