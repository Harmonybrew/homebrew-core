class Plow < Formula
  desc "High-performance and real-time metrics displaying HTTP benchmarking tool"
  homepage "https://deepwiki.com/six-ddc/plow"
  url "https://github.com/six-ddc/plow/archive/refs/tags/v1.4.0.tar.gz"
  sha256 "e1b706c8aa137a09dc4061bd9a01c12ad8bb8e175d28d6180008a2a296349d91"
  license "Apache-2.0"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7bacfc74eec82c7112b923fea99497ea44b511b74c80ec2e0becae6de1898bbe"
  end

  depends_on "go" => :build

  allow_network_access! :test

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(ldflags: "-X main.version=#{version}")

    generate_completions_from_executable(bin/"plow", shell_parameter_format: "--completion-script-",
                                                     shells:                 [:bash, :zsh])
  end

  test do
    require "socket"

    server = TCPServer.new("127.0.0.1", 0)
    port = server.addr[1]
    begin
      responder = Thread.new do
        socket = server.accept
        socket.gets("\r\n\r\n")
        socket.print "HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\nok"
        socket.close
      end

      assert_match "2xx", shell_output("#{bin}/plow -n 1 --summary --listen= http://127.0.0.1:#{port}/")
    ensure
      responder.kill
      server.close
    end

    assert_match version.to_s, shell_output("#{bin}/plow --version")
  end
end
