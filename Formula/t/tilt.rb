class Tilt < Formula
  desc "Define your dev environment as code. For microservice apps on Kubernetes"
  homepage "https://tilt.dev/"
  url "https://github.com/tilt-dev/tilt.git",
      tag:      "v0.37.3",
      revision: "dc05fd90e17c644254c283cd54f8674dd41f7790"
  license "Apache-2.0"
  head "https://github.com/tilt-dev/tilt.git", branch: "master"

  no_autobump! because: :bumped_by_upstream

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0a6f8da6fb99c8d9165ca831b2be856e6ee33a7324d766576f02920cce57c85f"
  end

  depends_on "corepack" => :build unless OS.ohos? # for newer yarn
  depends_on "go" => :build
  depends_on "node" => :build
  # Harmonybrew: OHOS builds keep classic yarn because corepack is not packaged in
  # this tap; this preserves the existing evaluated dependencies and build behavior.
  depends_on "yarn" => :build if OS.ohos?

  deny_network_access!

  def fetch
    if OS.ohos?
      # Harmonybrew uses classic yarn rather than corepack; allow our newer node.
      system "yarn", "config", "set", "ignore-engines", "true"
    else
      ENV["COREPACK_ENABLE_DOWNLOAD_PROMPT"] = "0"
    end

    # Go dependencies are vendored, so only the frontend assets need
    # downloading; bundling them downloads yarn and npm packages.
    system "make", "build-js"
  end

  def install
    ENV["CGO_ENABLED"] = "1"
    ldflags = %W[
      -X main.version=#{version}
      -X main.commit=#{Utils.git_head}
      -X main.date=#{time.iso8601}
    ]
    system "go", "build", *std_go_args(ldflags:), "./cmd/tilt"

    generate_completions_from_executable(bin/"tilt", shell_parameter_format: :cobra)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/tilt version")

    assert_match "Error: No tilt apiserver found: tilt-default", shell_output("#{bin}/tilt api-resources 2>&1", 1)
  end
end
