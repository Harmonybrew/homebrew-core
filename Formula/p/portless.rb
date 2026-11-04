class Portless < Formula
  desc "Replace port numbers with stable, named local URLs for humans and agents"
  homepage "https://portless.sh"
  url "https://registry.npmjs.org/portless/-/portless-0.15.12.tgz"
  sha256 "ebf63e1c97079c9c6829a79c4a445408ad3267ca3c1a50b9167c4e5470e32b5b"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "03513fed27254f44361668332482b8a2e70b75fdf4fe8c088d3ed10c90cedf03"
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
