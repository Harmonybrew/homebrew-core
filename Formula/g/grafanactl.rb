class Grafanactl < Formula
  desc "CLI to interact with Grafana"
  homepage "https://grafana.github.io/grafanactl/"
  url "https://github.com/grafana/grafanactl/archive/refs/tags/v0.1.10.tar.gz"
  sha256 "c3a3fef02f073aa92fb7b62c6f60a26e80fe794cf158f86830fe38ff053035fd"
  license "Apache-2.0"
  head "https://github.com/grafana/grafanactl.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "badaddcf0be9b03d538ea4e0771715f12073dd1ccbd3787e48a8d0a05eb5c730"
  end

  deprecate! date: "2026-07-17", because: :deprecated_upstream, replacement_formula: "gcx"
  disable! date: "2027-01-17", because: :deprecated_upstream, replacement_formula: "gcx"

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args(ldflags: :goreleaser), "./cmd/grafanactl"

    generate_completions_from_executable(bin/"grafanactl", shell_parameter_format: :cobra)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/grafanactl --version").strip
    assert_match "current-context: default", shell_output("#{bin}/grafanactl config view")
  end
end
