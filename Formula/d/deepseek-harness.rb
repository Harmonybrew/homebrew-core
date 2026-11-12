class DeepseekHarness < Formula
  desc "Open-source agent harness developed by DeepSeek AI"
  homepage "https://github.com/deepseek-ai/deepseek-harness"
  url "https://github.com/deepseek-ai/deepseek-harness/archive/refs/tags/dsh-v0.2.2-rc.2.tar.gz"
  sha256 "d376fe64ec4b7c9b5837fb1155ed3a48e7e0e5f5b0aae0b91d9fb836daa8c20e"
  version "0.2.2-rc.2"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c659b1335799a37f6fa000948624ef3a683fe6c377a8e824d47f6e0ff6b44ead"
  end

  resource "lightningcss-wasm" do
    url "https://registry.npmjs.org/lightningcss-wasm/-/lightningcss-wasm-1.33.0.tgz"
    sha256 "266866c1b0efd7ca5307fe312411e4f1895b997086fb76f392ec5b60aadf31c8"
  end

  depends_on "cmake" => :build
  depends_on "pnpm@11" => :build
  depends_on "bash"
  depends_on "node"
  depends_on "ripgrep"

  def install
    patch_dir = File.expand_path("../../Patches/deepseek-harness", __dir__)

    libexec.install Dir["*"]

    Dir.chdir libexec do
      system "patch", "-p1", "-d", ".", "-i", File.join(patch_dir, "0001-openharmony-runtime-compat.patch")

      system "pnpm", "install", "--frozen-lockfile", "--ignore-scripts"

      lightningcss = File.expand_path(Dir["node_modules/.pnpm/lightningcss@*/node_modules/lightningcss"].max || raise("lightningcss package not found"))
      resource("lightningcss-wasm").stage do
        (Pathname(lightningcss)/"wasm").install Dir["*"]
      end
      (Pathname(lightningcss)/"node/index.js").atomic_write <<~JS
        module.exports = require("../wasm/wasm-node.cjs")
      JS

      libreoffice = Pathname("node_modules/.pnpm/@deepseek-ai+libreoffice-kit@0.2.3/node_modules")
      system "patch", "-p1", "-d", libreoffice, "-i", File.join(patch_dir, "0002-system-fonts-openharmony.patch")

      koffi = Pathname("node_modules/.pnpm/koffi@3.1.1/node_modules")
      system "patch", "-p1", "-d", koffi, "-i", File.join(patch_dir, "0003-koffi-openharmony-build.patch")
      Dir.chdir(koffi/"koffi") do
        system "node", "./cnoke.cjs", "-P", ".", "-D", "src/koffi", "--prebuild", "--release"
      end

      node_gyp = File.expand_path(Dir["node_modules/.pnpm/node-gyp@*/node_modules/node-gyp/bin/node-gyp.js"].max || raise("node-gyp not found"))
      node_pty = Dir["node_modules/.pnpm/node-pty@1.2.0-beta.15*/node_modules/node-pty"].max || raise("node-pty not found")
      Dir.chdir(node_pty) { system "node", node_gyp, "rebuild" }

      %w[0.25.12 0.28.1 0.28.2].each do |esbuild_version|
        Dir.chdir("node_modules/.pnpm/esbuild@#{esbuild_version}/node_modules/esbuild") do
          system "node", "install.js"
        end
      end

      with_env "DSH_CLIENT_COMMIT_HASH" => "ddac96760b6edf8fa0fe17cbdcf0b512f4c12b2c" do
        system "pnpm", "run", "build"
      end
    end

    (bin/"dsh").write <<~EOS
      #!/bin/sh
      export OPENSSL_armcap=0
      exec "#{formula_opt_bin("node")/"node"}" --expose-internals "#{libexec/"apps/cli/lib/bin.js"}" "$@"
    EOS
    (bin/"dsh").chmod 0755
  end

  def caveats
    <<~EOS
      Run `dsh` command to use deepseek-harness:

        Web UI:   dsh web
        One-shot: dsh --profile headless "..."
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/dsh --version")

    # Boot the Web UI on an OS-assigned port and verify the browser handshake
    # (303 + session cookie, then the app HTML) actually serves.
    log = testpath/"dsh-web.log"
    pid = spawn({}, "#{bin}/dsh", "web", "--no-open", "--port", "0", out: log.to_s, err: log.to_s)
    alive = lambda do
      Process.kill(0, pid)
      true
    rescue Errno::ESRCH, Errno::EPERM
      false
    end
    begin
      url = nil
      60.times do
        url = log.exist? ? log.read[/dsh web: (\S+)/, 1] : nil
        break if url
        raise "dsh web exited before serving" unless alive.call
        sleep 0.5
      end
      assert url, "dsh web did not print its URL within 30s"

      jar = testpath/"cookies.txt"
      html = testpath/"index.html"
      code = shell_output("curl -sL -c #{jar} -b #{jar} -o #{html} -w %{http_code} '#{url}'").strip
      assert_equal "200", code
      assert_match(/<!doctype html/i, html.read)
    ensure
      begin
        Process.kill("TERM", pid) if pid
      rescue Errno::ESRCH, Errno::EPERM
        # server already exited
      end
    end
  end
end
