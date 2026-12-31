class DeepseekHarness < Formula
  desc "Open-source agent harness developed by DeepSeek AI"
  homepage "https://github.com/deepseek-ai/deepseek-harness"
  url "https://github.com/deepseek-ai/deepseek-harness/archive/refs/tags/dsh-v0.4.0-rc.2.tar.gz"
  sha256 "030fb396ba6147adb8c4a1a6861fd848cdef604b8234417d857eca00b54311f8"
  license "MIT"

  # npm `next` carries the rc line while `latest` may lag behind it, so read the
  # published version list and take the newest entry instead of trusting a
  # dist-tag. alpha/beta builds are filtered out because this formula tracks the
  # rc line.
  livecheck do
    url "https://registry.npmjs.org/@deepseek-ai/dsh"
    strategy :json do |json|
      json["versions"].keys.grep_v(/-(?:alpha|beta|dev)\./i)
    end
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "58a87def39ceff105395b319244fe4526c0f1d9129eff48750782a6ede7acb62"
  end

  resource "lightningcss-wasm" do
    url "https://registry.npmjs.org/lightningcss-wasm/-/lightningcss-wasm-1.33.0.tgz"
    sha256 "266866c1b0efd7ca5307fe312411e4f1895b997086fb76f392ec5b60aadf31c8"
  end

  depends_on "cmake" => :build
  depends_on "git" => :build
  depends_on "pnpm@11" => :build
  depends_on "bash"
  depends_on "node"
  depends_on "ripgrep"

  def install
    require "json"

    patch_dir = File.expand_path("../../Patches/deepseek-harness", __dir__)
    source_patch = File.join(patch_dir, "0001-openharmony-runtime-compat.patch")
    runtime = buildpath/"runtime"
    runtime.mkpath

    system "patch", "-p1", "-d", ".", "-i", source_patch
    system "pnpm", "install", "--frozen-lockfile", "--ignore-scripts"

    lightningcss = File.expand_path(Dir["node_modules/.pnpm/lightningcss@*/node_modules/lightningcss"].max || raise("lightningcss package not found"))
    resource("lightningcss-wasm").stage do
      (Pathname(lightningcss)/"wasm").install Dir["*"]
    end
    (Pathname(lightningcss)/"node/index.js").atomic_write <<~JS
      module.exports = require("../wasm/wasm-node.cjs")
    JS

    esbuild_packages = Dir["node_modules/.pnpm/esbuild@*/node_modules/esbuild"].select do |esbuild|
      File.read(Pathname(esbuild)/"install.js").include?("openharmony")
    end
    raise "no OpenHarmony-compatible esbuild package found" if esbuild_packages.empty?
    esbuild_packages.each do |esbuild|
      Dir.chdir(esbuild) { system "node", "install.js" }
    end

    # The source archive has no Git metadata; resolve the release tag it represents.
    tag_ref = "refs/tags/dsh-v#{version}"
    refs = Utils.safe_popen_read("git", "ls-remote", "#{homepage}.git", tag_ref, "#{tag_ref}^{}")
    refs = refs.lines.filter_map do |line|
      commit, ref = line.split
      [ref, commit] if commit && ref
    end.to_h
    client_commit = refs["#{tag_ref}^{}"] || refs[tag_ref]
    raise "cannot resolve #{tag_ref} in #{homepage}" unless client_commit&.match?(/\A[0-9a-f]{40}\z/)

    # tsrs has no OpenHarmony binary; select the repository's pure-JS TypeScript 6 compiler.
    with_env "DSH_CLIENT_COMMIT_HASH" => client_commit, "DSH_TYPESCRIPT_COMPILER" => "typescript6" do
      system "pnpm", "run", "build:official"
      system "pnpm", "run", "release:pack", "--family", "vendor", "--out", "dist/npm/vendor", "--concurrency", "8"
      system "pnpm", "run", "release:pack", "--family", "dsh", "--out", "dist/npm/dsh", "--concurrency", "8"
    end
    native_packages = buildpath/"dist/npm/native"
    native_packages.mkpath
    system "pnpm", "--dir", "native/system/packages/entry", "pack", "--pack-destination", native_packages

    selected = Dir["dist/npm/vendor/*.tgz"].map { |path| Pathname(path) }
    selected += Dir[native_packages/"*.tgz"].map { |path| Pathname(path) }
    local_dsh_packages = %w[
      @deepseek-ai/dsh
      @deepseek-ai/dsh-app-boot
      @deepseek-ai/dsh-attachment-local
      @deepseek-ai/dsh-web-app
      @deepseek-ai/dsh-client-resources
      @deepseek-ai/dsh-client-ui-settings-general
      @deepseek-ai/dsh-client-ui-sidebar-documentpreview
      @deepseek-ai/dsh-credentials-local
      @deepseek-ai/dsh-sandbox-local
      @deepseek-ai/dsh-session-persistence-jsonl
      @deepseek-ai/dsh-subprocess-local
      @deepseek-ai/dsh-terminal-bash
      @deepseek-ai/dsh-util-ripgrep
    ]
    selected += local_dsh_packages.map do |package_name|
      filename = "#{package_name.delete_prefix("@").tr("/", "-")}-#{version}.tgz"
      tarball = Pathname("dist/npm/dsh")/filename
      raise "#{package_name}: expected tarball #{filename}" unless tarball.file?

      tarball
    end

    sharp_manifest_path = Dir["node_modules/.pnpm/sharp@*/node_modules/sharp/package.json"].max
    raise "sharp package not found" unless sharp_manifest_path
    sharp_manifest = JSON.parse(File.read(sharp_manifest_path))

    # Upstream no longer lists the WASM engine as an optional dependency; read
    # the exact compatible engine version from the installed Node API package.
    libreoffice_kit_path = Dir["node_modules/.pnpm/@deepseek-ai+libreoffice-kit@*/node_modules/@deepseek-ai/libreoffice-kit"].max
    raise "libreoffice-kit package not found" unless libreoffice_kit_path
    libreoffice_wasm_version = File.read(Pathname(libreoffice_kit_path)/"lib/index.js")[/\bwasm:\s*"([^"]+)"/, 1]
    raise "libreoffice-kit-wasm version not found" unless libreoffice_wasm_version
    manifests = selected.to_h do |tarball|
      manifest = JSON.parse(Utils.safe_popen_read("tar", "-xOf", tarball, "package/package.json"))
      [manifest.fetch("name"), manifest.merge("tarball" => File.expand_path(tarball))]
    end
    build_dependencies = manifests.transform_values { |manifest| "file:#{manifest.fetch("tarball")}" }
    installed_dependencies = manifests.transform_values { |manifest| manifest.fetch("version") }
    build_dependencies["@img/sharp-wasm32"] = sharp_manifest.fetch("version")
    build_dependencies["@deepseek-ai/libreoffice-kit-wasm"] = libreoffice_wasm_version
    installed_dependencies.merge!(build_dependencies.slice("@img/sharp-wasm32", "@deepseek-ai/libreoffice-kit-wasm"))
    runtime_manifest = {
      name: "dsh-runtime",
      version: "0.0.0",
      private: true,
    }
    File.write(runtime/"package.json", JSON.pretty_generate(runtime_manifest.merge(dependencies: build_dependencies)) + "\n")

    Dir.chdir(runtime) do
      system "npm", "install", "--ignore-scripts", "--omit=optional", "--package-lock=false",
             "--no-audit", "--no-fund", "--cache=#{buildpath/".npm-cache"}"

      File.write("package.json", JSON.pretty_generate(runtime_manifest.merge(dependencies: installed_dependencies)) + "\n")
      system "patch", "-p1", "-d", "node_modules", "-i", File.join(patch_dir, "0002-system-fonts-openharmony.patch")
      node_pty = JSON.parse(File.read("node_modules/node-pty/package.json"))
      node_pty_patch = buildpath/"patches"/"node-pty@#{node_pty.fetch("version")}.patch"
      raise "node-pty patch not found for #{node_pty.fetch("version")}" unless node_pty_patch.file?

      system "patch", "-p1", "-d", "node_modules/node-pty", "-i", node_pty_patch
      system "npm", "rebuild", "node-pty", "--no-audit", "--no-fund"

      koffi = Pathname("node_modules")
      system "patch", "-p1", "-d", koffi, "-i", File.join(patch_dir, "0003-koffi-openharmony-build.patch")
      Dir.chdir(koffi/"koffi") do
        system "node", "./cnoke.cjs", "-P", ".", "-D", "src/koffi", "--prebuild", "--release"
      end
    end

    libexec.install runtime/"package.json", runtime/"node_modules"
    (bin/"dsh").write <<~EOS
      #!/bin/sh
      export OPENSSL_armcap=0
      exec "#{formula_opt_bin("node")/"node"}" --expose-internals "#{libexec/"node_modules"/"@deepseek-ai"/"dsh"/"lib"/"bin.js"}" "$@"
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
