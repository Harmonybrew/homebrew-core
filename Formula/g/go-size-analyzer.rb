class GoSizeAnalyzer < Formula
  desc "Analyzing the dependencies in compiled Golang binaries"
  homepage "https://gsa.zxilly.dev/"
  url "https://github.com/Zxilly/go-size-analyzer/archive/refs/tags/v1.15.0.tar.gz"
  sha256 "6a1f942df8d6f320cd0ed39467a5a2b1975e18eb55b882ce55f0edeb28b88fa1"
  license "AGPL-3.0-only"
  head "https://github.com/Zxilly/go-size-analyzer.git", branch: "master"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e674c0a52c2de961ea22b2a2b4f6f0fa1a67a7ccc75150d8548fc8dce01ac8e3"
  end

  depends_on "go" => [:build, :test]
  depends_on "node" => :build
  depends_on "pnpm@10" => :build # frozen build (default on CI) needs upstream changes for pnpm 11

  conflicts_with "gwenhywfar", because: "both install `gsa` binaries"

  deny_network_access!

  if OS.ohos?
    # Vite 8 defaults CSS minification to lightningcss, which has no
    # OpenHarmony native module; use esbuild's OpenHarmony WASM fallback.
    patch do
      file "Patches/go-size-analyzer/0001-ohos-use-esbuild-css-minify.patch"
    end

    # TypeScript 7 only ships native platform binaries for macOS, Linux and
    # Windows; the bundled TypeScript 6 JS compiler is available as `tsc6`.
    patch do
      file "Patches/go-size-analyzer/0002-ohos-use-tsc6.patch"
    end
  end

  def fetch
    # Prevent pnpm from downloading another copy due to `packageManager` feature
    odie "Switch to `pnpm with current`!" if deps.map(&:name).exclude?("pnpm@10")
    (buildpath/"ui/pnpm-workspace.yaml").write <<~YAML
      managePackageManagerVersions: false
    YAML

    system "pnpm", "--dir", "ui", "fetch"
    system "go", "mod", "download"
  end

  def install
    system "pnpm", "--offline", "--dir", "ui", "install", "--frozen-lockfile"
    system "pnpm", "--dir", "ui", "build:ui"

    mv "ui/dist/webui/index.html", "internal/webui/index.html"

    # Set experimental feature for go
    ENV["GOEXPERIMENT"] = "jsonv2"

    ldflags = %W[
      -X github.com/Zxilly/go-size-analyzer.version=#{version}
      -X github.com/Zxilly/go-size-analyzer.buildDate=#{time.iso8601}
      -X github.com/Zxilly/go-size-analyzer.dirtyBuild=false
    ]

    system "go", "build", *std_go_args(ldflags:, tags: "embed", output: bin/"gsa"), "./cmd/gsa"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/gsa --version")

    (testpath/"hello.go").write <<~GO
      package main

      func main() {
        println("Hello, World")
      }
    GO

    system "go", "build", testpath/"hello.go"

    output = shell_output("#{bin}/gsa #{testpath}/hello 2>&1")
    assert_match "runtime", output
    assert_match "main", output
  end
end
