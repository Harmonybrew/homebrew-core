class Portless < Formula
  desc "Replace port numbers with stable, named local URLs for humans and agents"
  homepage "https://portless.sh"
  url "https://registry.npmjs.org/portless/-/portless-0.17.0.tgz"
  sha256 "35f968ca38d4f61ef2c3905d5f40446ee1316c403af7797f88ac0d25c1bdb84b"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ba303a6f03931d40f97e09914767e8a44c94ae36de22e5c11c9898aebd7dd3ec"
  end

  if OS.ohos?
    # OHOS procps lacks the BSD-style `ps` flags used to enumerate process
    # trees and to read process start times; use POSIX `ps` and /proc instead.
    patch do
      file "Patches/portless/0001-ohos-process-helpers.patch"
    end
  end

  depends_on "node"

  def install
    if OS.ohos?
      # The published package only lists darwin/linux/win32 in its "os" field,
      # so npm rejects this pure-JavaScript package with EBADPLATFORM on OHOS.
      inreplace "package.json", /"os": \[\s*"darwin",\s*"linux",\s*"win32"\s*\]/,
                '"os": ["darwin", "linux", "win32", "openharmony"]'
    end

    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    proxy_port = free_port
    server = testpath/"server.js"
    expected_url = "http://myapp.localhost:#{proxy_port}"
    expected_body = "Brewed fresh"

    server.write <<~JS
      const http = require("http");
      const body = "#{expected_body}";

      http.createServer((_req, res) => {
        res.writeHead(200, { "Content-Type": "text/plain" });
        res.end(body);
      }).listen(Number(process.env.PORT), process.env.HOST);
    JS

    ENV["HOME"] = testpath
    ENV["PORTLESS_PORT"] = proxy_port.to_s
    ENV["PORTLESS_STATE_DIR"] = (testpath/".portless").to_s
    ENV["PORTLESS_HTTPS"] = "0"

    pid = spawn bin/"portless", "myapp", formula_opt_bin("node")/"node", server

    if OS.ohos?
      # The proxy starts listening before the route is registered, and curl
      # does not retry the brief 404, so wait for registration to complete.
      sleep 2
    end

    begin
      output = shell_output("curl --silent --fail --retry-connrefused --retry 5 #{expected_url}")
      assert_equal expected_body, output

      assert_match "Proxy stopped.", shell_output("#{bin}/portless proxy stop")
    ensure
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
