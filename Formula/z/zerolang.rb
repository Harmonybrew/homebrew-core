class Zerolang < Formula
  desc "AI-native machine-code development system"
  homepage "https://zerolang.ai/"
  url "https://github.com/vercel-labs/zerolang/archive/refs/tags/v0.19.0.tar.gz"
  sha256 "e49418ed373235c92e1defd01fe4b42ca5f74005c19114ae00eb1166ad47446d"
  license "Apache-2.0"
  head "https://github.com/vercel-labs/zerolang.git", branch: "main"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "bdd27ad07ee9d6def8e45fb5171deebb6797d1e32023f7af95b18f1d579b3c4f"
  end

  depends_on "node"

  deny_network_access!

  def install
    libexec.install "catalog", "package.json", "src"
    # The source archive ships group-writable catalog entries, which zerolang rejects
    chmod_R "go-w", libexec/"catalog" if OS.ohos?
    # The bundled catalog is rejected as untrusted when the Cellar is group-writable unless set explicitly
    (bin/"zero").write_env_script formula_opt_bin("node")/"node", libexec/"src/cli.ts",
                                  ZERO_CATALOG_DIR: "${ZERO_CATALOG_DIR:-#{libexec}/catalog}"

    # The isolated guest helper requires Linux landlock headers, which the OpenHarmony sysroot lacks
    # The isolated guest helper that runs leaves only supports Linux
    if OS.linux? && !OS.ohos?
      system ENV.cc, "-std=c11", "-O2", "-o", "guest-exec", "native/guest-exec.c"
      (libexec/"dist").install "guest-exec"
    end
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/zero --version")

    leaf = "31 c0 48 85 f6 74 11 31 d2 0f b6 0c 17 48 01 c8 48 ff c2 48 39 f2 72 f1 c3"
    system bin/"zero", "create", "demo", "--range", "leaf_sum:4096:64", "--leaf", leaf
    system bin/"zero", "edit", "--project", "demo", "--range", "leaf_sum", "--offset", "13",
                       "--expected", "48 01 c8", "--new", "48 01 d0"
    output = JSON.parse(shell_output("#{bin}/zero observe --project demo"))
    assert_equal leaf.sub("48 01 c8", "48 01 d0"), output["bytes_hex"]
    assert_equal "verified", JSON.parse(shell_output("#{bin}/zero receipt --project demo"))["code"]
  end
end
