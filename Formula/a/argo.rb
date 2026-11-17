class Argo < Formula
  desc "Get stuff done with container-native workflows for Kubernetes"
  homepage "https://argoproj.io"
  url "https://github.com/argoproj/argo-workflows.git",
      tag:      "v4.1.6",
      revision: "43021573c5a35cbafae009043c132dfcef43a112"
  license "Apache-2.0"
  head "https://github.com/argoproj/argo-workflows.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4f90535bf13e94df0d8bf4214b0da5375a602f1547371c5c8311299aeeb512ca"
  end

  depends_on "go" => :build
  depends_on "node" => :build
  depends_on "yarn" => :build

  if OS.ohos?
    # esbuild 0.28.2 ships a native openharmony-arm64 package. Upgrade the
    # UI's transitive esbuild and allow Yarn to install that optional package.
    patch do
      file "Patches/argo/0001-ohos-esbuild-openharmony.patch"
    end
  end

  def install
    # this needs to be remove to prevent multiple 'operation not permitted' errors
    inreplace "Makefile", "CGO_ENABLED=0", ""
    system "make", "dist/argo", "-j1"
    bin.install "dist/argo"

    generate_completions_from_executable(bin/"argo", "completion")
  end

  test do
    assert_match "argo: v#{version}", shell_output("#{bin}/argo version")

    # argo consumes the Kubernetes configuration with the `--kubeconfig` flag
    # Since it is an empty file we expect it to be invalid
    touch testpath/"kubeconfig"
    assert_match "invalid configuration",
      shell_output("#{bin}/argo lint --kubeconfig ./kubeconfig ./kubeconfig 2>&1", 1)
  end
end
