class ClaudeCodeRouter < Formula
  desc "Tool to route Claude Code requests to different models and customize any request"
  homepage "https://musistudio.github.io/claude-code-router/"
  url "https://registry.npmjs.org/@musistudio/claude-code-router/-/claude-code-router-3.1.1.tgz"
  sha256 "3a7cb06f392090ad77fa9174ed412c4e408b926c96bcb511b62140bd6bebba5a"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7b262fe8b69568ae6864cf394a5a0fe30c29d87405885d5cf8a2e0e53bc9fad3"
  end

  depends_on "node"

  if OS.ohos?
    # Minimal C++20 <source_location> stub header for the better-sqlite3
    # native addon rebuild on OHOS (see install).
    patch do
      file "Patches/claude-code-router/0001-add-ohos-source_location.patch"
    end
  end

  def install
    system "npm", "install", *std_npm_args

    if OS.ohos?
      # Rebuild better-sqlite3 native addon for OHOS.
      # OHOS Clang 15 libc++ lacks the C++20 <source_location> header that
      # Node.js v26 V8 headers require, so we provide a stub.
      better_sqlite3_dir = libexec/"lib/node_modules/@musistudio/claude-code-router/node_modules/better-sqlite3"
      if better_sqlite3_dir.exist?
        ohos_stub_include = buildpath/"ohos_stub/include"
        ohos_stub_include.mkpath
        cp buildpath/"source_location",
           ohos_stub_include/"source_location"

        cd better_sqlite3_dir do
          ENV.append "CXXFLAGS", "-I#{ohos_stub_include}"
          system "npx", "--yes", "node-gyp", "rebuild", "--release"
        end
      end
    else
      # better-sqlite3's prebuilt binary is skipped by the sandbox, so build it via node-gyp.
      cd libexec/"lib/node_modules/@musistudio/claude-code-router/node_modules/better-sqlite3" do
        system "npm", "run", "build-release"
      end
    end

    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    if OS.ohos?
      # ccr exits with code 1 when no models are configured, but the binary
      # should run successfully without the "Could not locate the bindings file"
      # error from better-sqlite3.
      assert_match "No available models",
                   shell_output("#{bin}/ccr version 2>&1", 1)
      assert_match "No available models",
                   shell_output("#{bin}/ccr status 2>&1", 1)
    else
      (testpath/".claude-code-router/config.json").write <<~JSON
        {
          "Providers": [
            {
              "name": "test",
              "api_base_url": "https://api.test.local/v1/chat/completions",
              "api_key": "sk-test",
              "models": ["test-model"]
            }
          ],
          "Router": { "default": "test,test-model" }
        }
      JSON

      output_log = testpath/"output.log"
      spawn bin/"ccr", "start", "--port", free_port.to_s, "--no-gateway", [:out, :err] => output_log.to_s

      30.times do
        break if output_log.exist? && output_log.read.include?("CCR service started")

        sleep 1
      end

      assert_match "CCR service stopped", shell_output("#{bin}/ccr stop")
    end
  end
end
