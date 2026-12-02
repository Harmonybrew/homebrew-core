class Nelm < Formula
  desc "Kubernetes deployment tool that manages and deploys Helm Charts"
  homepage "https://github.com/werf/nelm"
  url "https://github.com/werf/nelm/archive/refs/tags/v2.3.0.tar.gz"
  sha256 "b0ec3ec476254555182e566c906668a59dbc96e69c173a7b0ef6447eb2b5bc97"
  license "Apache-2.0"
  head "https://github.com/werf/nelm.git", branch: "main"

  # Upstream may indicate an unstable release by marking it as pre-release,
  # appending an unstable suffix to the tag (e.g. "v1.2.3-alpha.1"), or
  # appending unstable text to the release title (e.g. "v1.2.3 [alpha]").
  # Unstable versions are not always marked as pre-release, so we have to check
  # multiple releases to reliably identify stable versions.
  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :github_releases do |json, regex|
      json.map do |release|
        next if release["draft"] || release["prerelease"]

        next if release["name"]&.match?(/(alpha|beta|dev|rc)/i)

        match = release["tag_name"]&.match(regex)
        next if match.blank?

        match[1]
      end
    end
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "53d3fe3bebde256af3deb12e3eb51123d69e7999ddb95761cc26ed6991d14031"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    ldflags = %W[-X github.com/werf/nelm/v2/pkg/common.Version=#{version}]
    system "go", "build", *std_go_args(ldflags:), "./cmd/nelm"

    generate_completions_from_executable(bin/"nelm", shell_parameter_format: :cobra)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/nelm version")

    (testpath/"Chart.yaml").write <<~YAML
      apiVersion: v2
      name: mychart
      version: 1.0.0
      dependencies:
      - name: cert-manager
        version: 1.13.3
        repository: https://127.0.0.1
    YAML
    assert_match "Error: no cached repository", shell_output("#{bin}/nelm chart dependency download 2>&1", 1)
  end
end
