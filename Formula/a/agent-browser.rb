class AgentBrowser < Formula
  desc "Browser automation CLI for AI agents"
  homepage "https://agent-browser.dev/"
  url "https://github.com/vercel-labs/agent-browser/archive/refs/tags/v0.43.0.tar.gz"
  sha256 "ed52840279526f057977a98e99d60fe0ab760122ee73ce11f4cf050e47938913"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "35887c93435496be77222af22c4521852162d6b218ceaee39720eef9be948628"
  end

  depends_on "pnpm@11" => :build
  depends_on "rust" => :build
  depends_on "node"

  allow_network_access! :build

  if OS.ohos?
    # TypeScript 7 and lightningcss only publish native bindings for macOS,
    # Linux and Windows; use their JS and WASM implementations instead.
    patch do
      file "Patches/agent-browser/0001-ohos-workspace-overrides.patch"
    end

    # Generated from pnpm-workspace.yaml by pnpm; only the overrides above
    # are semantic changes.
    patch do
      file "Patches/agent-browser/0002-ohos-pnpm-lock.patch"
    end

    # Tailwind oxide has no OHOS binary, so build it from matching source.
    resource "tailwindcss" do
      url "https://github.com/tailwindlabs/tailwindcss/archive/refs/tags/v4.2.2.tar.gz"
      sha256 "b8ff36e8115f56883638d593563418ee279be9f8304107add89f79d9cbf5b147"
    end
  end

  def install
    # Build the dashboard before Cargo embeds it in the native CLI.
    system "pnpm", "install", "--frozen-lockfile", "--filter", "dashboard", "--ignore-scripts"
    # Homebrew places HOME inside the workspace, so Next needs an explicit root.
    inreplace "packages/dashboard/next.config.ts", '  output: "export",',
              "  output: \"export\",\n  turbopack: { root: #{buildpath.to_s.inspect} },"
    if OS.ohos?
      oxide = buildpath.glob("node_modules/.pnpm/@tailwindcss+oxide@*/node_modules/@tailwindcss/oxide").first
      odie "Could not find @tailwindcss/oxide in pnpm store" if oxide.nil?
      oxide_version = (oxide/"package.json").read[/"version":\s*"([^"]+)"/, 1]
      resource_version = resource("tailwindcss").version.to_s
      if oxide_version != resource_version
        odie "@tailwindcss/oxide #{oxide_version} does not match tailwindcss resource #{resource_version}"
      end
      resource("tailwindcss").stage do
        system "cargo", "build", "--lib", "--release", "--locked",
               "--target", "aarch64-unknown-linux-ohos",
               "--manifest-path", "crates/node/Cargo.toml"
        cp "target/aarch64-unknown-linux-ohos/release/libtailwind_oxide.so",
           oxide/"tailwindcss-oxide.openharmony-arm64.node"
      end
      # Next's Turbopack requires a native @next/swc build; use webpack instead.
      system "pnpm", "--dir", "packages/dashboard", "run", "build", "--webpack"
    else
      system "pnpm", "run", "build:dashboard"
    end

    # Install the source-built CLI instead of npm's prebuilt platform packages.
    system "cargo", "install", *std_cargo_args(path: "cli", root: libexec)
    libexec.install "skills", "skill-data"
    bin.install_symlink libexec/"bin/agent-browser"
  end

  def caveats
    <<~EOS
      To complete the installation, run:
        agent-browser install
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/agent-browser --version")

    sessions = JSON.parse(shell_output("#{bin}/agent-browser --json session list"))
    assert_equal true, sessions["success"]
    assert_empty sessions.dig("data", "sessions")

    skill = JSON.parse(shell_output("#{bin}/agent-browser --json skills get core"))
    assert_equal true, skill["success"]
    assert_equal "core", skill["data"].first["name"]

    shell_output("#{bin}/agent-browser nonexistentcommand 2>&1", 1)
  end
end
