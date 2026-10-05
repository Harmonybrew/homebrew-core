class Envd < Formula
  desc "Reproducible development environment for AI/ML"
  homepage "https://envd.tensorchord.ai"
  url "https://github.com/tensorchord/envd/archive/refs/tags/v1.3.5.tar.gz"
  sha256 "a356b852f6a3c808666cd9e1afcebcc183c59f1b9f755291005cead411dc53d1"
  license "Apache-2.0"
  head "https://github.com/tensorchord/envd.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "19031d68f0478a92ab13a044c662c4e17302fd1108916c60127878621787c31e"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    ldflags = %W[
      -X github.com/tensorchord/envd/pkg/version.buildDate=#{time.iso8601}
      -X github.com/tensorchord/envd/pkg/version.version=#{version}
      -X github.com/tensorchord/envd/pkg/version.gitTag=v#{version}
      -X github.com/tensorchord/envd/pkg/version.gitCommit=#{tap.user}
      -X github.com/tensorchord/envd/pkg/version.gitTreeState=clean
    ]
    system "go", "build", *std_go_args(ldflags:), "./cmd/envd"
    generate_completions_from_executable(bin/"envd", "completion", "--no-install", "--shell")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/envd version --short")

    ENV["DOCKER_HOST"] = "unix://#{testpath}/invalid.sock"
    # Harmonybrew: on OHOS the Docker client reports a different connection error
    # than the one upstream matches, so accept all known variants there.
    expected = if OS.ohos?
      /failed to list containers: (?:Cannot connect to the Docker daemon|permission denied while trying to connect to the Docker daemon|failed to connect to the docker API)/
    else
      "failed to list containers: failed to connect to the docker API"
    end
    assert_match expected, shell_output("#{bin}/envd env list 2>&1", 1)
  end
end
