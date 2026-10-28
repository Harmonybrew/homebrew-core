class Opencode < Formula
  desc "AI coding agent, built for the terminal"
  homepage "https://opencode.ai"
  url "https://github.com/anomalyco/opencode/archive/refs/tags/v2.2.0.tar.gz"
  sha256 "0b1c39b2eec8a5c5d9391f5d3072043cf7817bef0624887e086cac060456e11f"
  license "MIT"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    throttle days: 1
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "9143ff3c7ba5a956c491e6efc562ab5fd856fcff62716d16674c1e2e5100c0f7"
  end

  depends_on "bun" => :build
  depends_on "python@3.15" => :build
  depends_on "rust" => :build
  depends_on "zig@0.16" => :build
  depends_on "ripgrep"

  on_linux do
    depends_on "icu4c@79" unless OS.ohos?
  end

  if OS.ohos?
    depends_on "lld@21" => :build
    depends_on "node" => :build
    depends_on "ohos-sdk-native" => :build
    depends_on "python@3.14" => :build
  end

  resource "opencode-pty" do
    url "https://github.com/anomalyco/opencode-pty/archive/refs/tags/v0.3.1.tar.gz"
    sha256 "101efcfde719cd9ead649d1fc1e1c31a31e89c854bf63b9cd2e977a7661f18a0"

    livecheck do
      url "https://raw.githubusercontent.com/anomalyco/opencode/refs/tags/v#{LATEST_VERSION}/packages/cli/package.json"
      strategy :json do |json|
        json.dig("dependencies", "@opencode-ai/pty")
      end
    end
  end

  # opencode-pty's build.rs requires a git checkout of the revision in its `ghostty-revision` file
  resource "ghostty" do
    url "https://github.com/ghostty-org/ghostty.git",
        revision: "ab0b9da9e88fcb4b0533a1854e84628f663930af"
    version "ab0b9da9e88fcb4b0533a1854e84628f663930af"

    livecheck do
      url "https://raw.githubusercontent.com/anomalyco/opencode/refs/tags/v#{LATEST_VERSION}/packages/cli/package.json"
      regex(/^(\h{40})$/i)
      strategy :json do |json, regex|
        pty_version = json.dig("dependencies", "@opencode-ai/pty")
        next if pty_version.blank?

        revision_url = "https://raw.githubusercontent.com/anomalyco/opencode-pty/refs/tags/v#{pty_version}/ghostty-revision"
        ghostty_revision = Homebrew::Livecheck::Strategy.page_content(revision_url)[:content]
        next if ghostty_revision.blank?

        ghostty_revision[regex, 1]
      end
    end
  end

  # Ghostty's `translate_c` dependency pins this archive in its build.zig.zon.
  # Zig fails to fetch it on macOS CI with `HttpHeadersOversize`.
  resource "aro" do
    url "https://github.com/vancluever/arocc/archive/ecbc5c799574e0da2758a961b12efa586007f03c.tar.gz"
    sha256 "aa54487bd727e8fa36744ff0a824dedb2f4ca45f4c2d4d9d2437cf5fd3d0ad1a"
  end

  if OS.ohos?
    # Sources for the npm packages which opencode needs at build time. Their
    # OHOS bindings are built below rather than substituted from a third party.
    resource "opentui" do
      url "https://github.com/anomalyco/opentui/archive/85339b24a1056b09bc729f488c99d6cfbe3a6125.tar.gz"
      sha256 "4dce46f0111245f17e8ccc28475d7998e3701b9e09b4c9f351ee92bb9505a46d"
    end

    resource "parcel-watcher" do
      url "https://github.com/parcel-bundler/watcher/archive/119f1ff04bb41c2369929e37274900c61b0a9f49.tar.gz"
      sha256 "62b13513f5c020ebccd6a5deb14d93301f69ce36dca3b9a4c1ee0acaa6a7bb6a"
    end

    resource "lightningcss" do
      url "https://github.com/parcel-bundler/lightningcss/archive/1d680fa14e9a089c92dc0929f869d6757ae91c30.tar.gz"
      sha256 "ab377f42f5aa2f7f85058408ab45dbd03caa65fe6c00f4fdc32b9611c4e51bb4"
    end

    resource "lightningcss-1.32" do
      url "https://github.com/parcel-bundler/lightningcss/archive/7f8a861bdee476fe90c89a8badeb3fd33a99c51a.tar.gz"
      sha256 "b9451f8a7bb1a9cf0cd905af3a23db2e963a6c3171a9272633e5fd03f2842198"
    end

    resource "tailwindcss" do
      url "https://github.com/tailwindlabs/tailwindcss/archive/refs/tags/v4.3.3.tar.gz"
      sha256 "e702ce2493505287e8f6cab2dd1e0c14f154e57c296854d4ded38bde5da2be6e"
    end

    # portable-pty's nix 0.28 predates OHOS support (nix >= 0.30 has it).
    resource "portable-pty" do
      url "https://static.crates.io/crates/portable-pty/0.9.0/download"
      sha256 "b4a596a2b3d2752d94f51fac2d4a96737b8705dddd311a32b9af47211f08671e"
    end

    # Bun rejects upstream OpenHarmony bindings marked with their historic
    # `os: none` compatibility value, so make those lockfile entries selectable.
    patch do
      file "Patches/opencode/0001-update-bun-lock.patch"
    end

    patch do
      file "Patches/opencode/0002-update-filesystem-watcher.patch"
    end

    patch do
      file "Patches/opencode/0003-update-build-target.patch"
    end

    patch do
      file "Patches/opencode/0004-allow-local-pty-binary.patch"
    end
  end

  def install
    # Build the persistent PTY helper from source instead of embedding the prebuilt npm binary
    (buildpath/"ghostty").install resource("ghostty")
    ENV["GHOSTTY_SOURCE_DIR"] = buildpath/"ghostty"
    cd "ghostty" do
      system "zig", "fetch", resource("aro").cached_download unless OS.ohos?
    end

    if OS.ohos?
      native_dir = buildpath/"native-addons"
      native_dir.mkpath
      patch_dir = Pathname(File.expand_path("../../Patches/opencode", __dir__))
      sdk = formula_opt_prefix("ohos-sdk-native")
      cargo = formula_opt_bin("rust")/"cargo"
      clang_dir = Pathname.glob("#{sdk}/llvm/lib/clang/*/lib/aarch64-linux-ohos").max
      odie "cannot find the OHOS Clang resource directory" if clang_dir.nil?
      lld = formula_opt_bin("lld@21")/"ld.lld"
      {
        "ohos-clang"   => sdk/"llvm/bin/aarch64-unknown-linux-ohos-clang",
        "ohos-clang++" => sdk/"llvm/bin/aarch64-unknown-linux-ohos-clang++",
      }.each do |name, compiler|
        wrapper = native_dir/name
        wrapper.write <<~SH
          #!/bin/sh
          exec "#{compiler}" "-fuse-ld=#{lld}" "$@"
        SH
        wrapper.chmod 0755
      end
      ENV["CC"] = native_dir/"ohos-clang"
      ENV["CXX"] = native_dir/"ohos-clang++"
      ENV["CC_aarch64_unknown_linux_ohos"] = ENV.fetch("CC")
      ENV["CXX_aarch64_unknown_linux_ohos"] = ENV.fetch("CXX")
      ENV["CARGO_TARGET_AARCH64_UNKNOWN_LINUX_OHOS_LINKER"] = ENV.fetch("CC")
      %w[zig@0.16 rust python@3.14].each do |name|
        formula = Formulary.factory(name)
        ([formula] + formula.recursive_dependencies.map(&:to_formula)).each do |dependency|
          lib = dependency.opt_lib
          ENV.prepend_path "LD_LIBRARY_PATH", lib if lib.directory?
        end
      end

      resource("opentui").stage do
        system "patch", "-p1", "-d", ".", "-i", patch_dir/"0006-opentui-native-build.patch"
        system "sh", "packages/native/scripts/prepare-zig-deps.sh"
        cd "packages/native" do
          system "zig", "build", "-Doptimize=ReleaseFast", "-Dlibrary-target=aarch64-linux-ohos",
                 "-Dohos-sysroot=#{sdk/"sysroot"}", "-Dohos-gcc-dir=#{clang_dir}"
        end
        cp "packages/native/lib/aarch64-linux-ohos/libopentui.so", native_dir/"libopentui.so"
      end

      resource("parcel-watcher").stage do
        python = formula_opt_bin("python@3.14")/"python3.14"
        ENV["npm_config_python"] = python
        system "npm", "install", *std_npm_args(prefix: false, ignore_scripts: true)
        node = formula_opt_prefix("node")
        node_gyp = node/"libexec/lib/node_modules/npm/node_modules/node-gyp/bin/node-gyp.js"
        system node/"bin/node", node_gyp, "rebuild", "--nodedir=#{node}", "--python=#{python}", "--", "-DOS=linux"
        cp "build/Release/watcher.node", native_dir/"watcher.node"
      end

      {
        "lightningcss"      => "liblightningcss_node-1.33.0.so",
        "lightningcss-1.32" => "liblightningcss_node-1.32.0.so",
      }.each do |source, artifact|
        resource(source).stage do
          system cargo, "build", "--release", "--package", "lightningcss_node"
          cp "target/release/liblightningcss_node.so", native_dir/artifact
        end
      end

      resource("tailwindcss").stage do
        system cargo, "build", "--release", "--package", "tailwind-oxide"
        cp "target/release/libtailwind_oxide.so", native_dir/"libtailwind_oxide.so"
      end
    end

    if OS.ohos?
      inreplace "ghostty/pkg/simdutf/build.zig",
                "target.result.abi == .androideabi)",
                "target.result.abi == .androideabi or target.result.abi == .ohos)"
      (buildpath/"portable-pty").install resource("portable-pty")
      inreplace "portable-pty/Cargo.toml", 'version = "0.28"', 'version = "0.31"'
    end

    resource("opencode-pty").stage do
      if OS.ohos?
        inreplace "Cargo.toml" do |s|
          s.gsub! 'nix = { version = "0.28"', 'nix = { version = "0.31"'
          s.gsub! 'portable-pty = "0.9.0"', %Q(portable-pty = { path = "#{buildpath}/portable-pty" })
        end
        system "cargo", "fetch"
      end
      system "cargo", "install", *std_cargo_args(root: buildpath/"opencode-pty")
    end
    ENV["OPENCODE_PTY_BIN"] = buildpath/"opencode-pty/bin/opencode-pty"

    ENV["OPENCODE_VERSION"] = version.to_s
    ENV["OPENCODE_CHANNEL"] = "latest"

    # Fix server errors when building with Bun 1.4.2 by disabling splitting
    # https://github.com/anomalyco/opencode/issues/48645
    # https://github.com/NixOS/nixpkgs/issues/563241
    inreplace "packages/cli/script/build.ts", "splitting: true,", "splitting: false,"

    system "bun", "install", "--frozen-lockfile"

    if OS.ohos?
      opentui = Pathname.pwd.glob("node_modules/.bun/@opentui+core@0.7.0*/node_modules/@opentui/core").first
      odie "cannot find the installed @opentui/core package" if opentui.nil?
      system "patch", "-p1", "-d", opentui, "-i", patch_dir/"0005-opentui-loader.patch"

      opentui_native = Pathname("node_modules/@opentui/core-openharmony-arm64")
      opentui_native.mkpath
      cp native_dir/"libopentui.so", opentui_native/"libopentui.so"
      (opentui_native/"package.json").write <<~JSON
        {
          "name": "@opentui/core-openharmony-arm64",
          "version": "0.7.0",
          "type": "module",
          "main": "index.js",
          "exports": {
            ".": {
              "bun": "./index.bun.js",
              "import": "./index.js",
              "default": "./index.js"
            }
          },
          "os": ["openharmony"],
          "cpu": ["arm64"]
        }
      JSON
      (opentui_native/"index.js").write <<~JS
        import { fileURLToPath } from "node:url"

        export default fileURLToPath(new URL("./libopentui.so", import.meta.url))
      JS
      (opentui_native/"index.bun.js").write <<~JS
        const module = await import("./libopentui.so", { with: { type: "file" } })

        export default module.default
      JS

      {
        "1.32.0" => "liblightningcss_node-1.32.0.so",
        "1.33.0" => "liblightningcss_node-1.33.0.so",
      }.each do |package_version, artifact|
        paths = Pathname.pwd.glob(
          "node_modules/.bun/lightningcss@#{package_version}*/node_modules/lightningcss",
        )
        odie "cannot find the installed lightningcss #{package_version} package" if paths.empty?
        paths.each do |path|
          cp native_dir/artifact, path/"lightningcss.openharmony-arm64.node"
        end
      end

      oxide_paths = Pathname.pwd.glob(
        "node_modules/.bun/@tailwindcss+oxide@4.3.3*/node_modules/@tailwindcss/oxide",
      )
      odie "cannot find the installed @tailwindcss/oxide package" if oxide_paths.empty?
      oxide_paths.each do |path|
        cp native_dir/"libtailwind_oxide.so", path/"tailwindcss-oxide.openharmony-arm64.node"
      end

      watcher_paths = Pathname.pwd.glob(
        "node_modules/.bun/@parcel+watcher@2.5.1*/node_modules/@parcel/watcher",
      )
      odie "cannot find the installed @parcel/watcher package" if watcher_paths.empty?
      watcher_paths.each do |path|
        (path/"build/Release").mkpath
        cp native_dir/"watcher.node", path/"build/Release/watcher.node"
      end
    end

    cd "packages/cli" do
      system "bun", "--bun", "./script/build.ts", "--single", "--skip-install"
      bin.install Pathname.pwd.glob("dist/cli-*/bin/opencode").first
    end

    generate_completions_from_executable(bin/"opencode", shell_parameter_format: "--completions=")
  end

  test do
    ENV["OPENCODE_DISABLE_AUTOUPDATE"] = "1"
    ENV["OPENCODE_DISABLE_MODELS_FETCH"] = "1"

    assert_match version.to_s, shell_output("#{bin}/opencode --version")

    (testpath/"opencode.json").write <<~JSON
      { "agent": { "brewtest": { "description": "Homebrew test agent", "prompt": "hi" } } }
    JSON
    # The standalone server listens on localhost, so network access can't be denied here
    entries = JSON.parse(shell_output("#{bin}/opencode api --standalone config.get"))
    project = entries.find { |entry| entry["path"] == (testpath/"opencode.json").realpath.to_s }
    assert_equal "hi", project.dig("info", "agents", "brewtest", "system")
  end
end
