class FlowCli < Formula
  desc "Command-line interface that provides utilities for building Flow applications"
  homepage "https://onflow.org"
  url "https://github.com/onflow/flow-cli/archive/refs/tags/v2.19.0.tar.gz"
  sha256 "6dc750c4ff4230b66220d136309b6820af17d45468c28f3adc14f9eefc536583"
  license "Apache-2.0"
  head "https://github.com/onflow/flow-cli.git", branch: "master"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "255b6e8f48da2a1a663170fcc6da5d57defce86f5f5ad1ecafe710e99b064ad7"
  end

  depends_on "go@1.26" => :build

  conflicts_with "flow", "flow-control", because: "both install `flow` binaries"

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "make", "cmd/flow/flow", "VERSION=v#{version}"
    bin.install "cmd/flow/flow"

    generate_completions_from_executable(bin/"flow", shell_parameter_format: :cobra)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/flow version")

    (testpath/"hello.cdc").write <<~CDC
      access(all) fun main() {
        log("Hello, world!")
      }
    CDC

    system bin/"flow", "cadence", "hello.cdc"
  end
end
