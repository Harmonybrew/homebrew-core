class Diffoci < Formula
  desc "Diff for Docker and OCI container images"
  homepage "https://github.com/reproducible-containers/diffoci"
  url "https://github.com/reproducible-containers/diffoci/archive/refs/tags/v0.2.0.tar.gz"
  sha256 "9aec34f3cd60b4985b4b6205e62586514448c53915ece2427886eb0e5039639d"
  license "Apache-2.0"
  head "https://github.com/reproducible-containers/diffoci.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "aa93af8e307000da0bafe5f37e373ad0238731994f4a1a3758bc6425ba9960de"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    ldflags = %W[-X github.com/reproducible-containers/diffoci/cmd/diffoci/version.Version=#{version}]
    system "go", "build", *std_go_args(ldflags:), "./cmd/diffoci"

    generate_completions_from_executable(bin/"diffoci", shell_parameter_format: :cobra)
  end

  test do
    # As root, diffoci uses /var/cache/diffoci, which the test sandbox cannot write.
    ENV["DIFFOCI_LOCAL_CACHE"] = (testpath/"cache").to_s if OS.ohos?
    assert_match "Backend: local", shell_output("#{bin}/diffoci info")

    assert_match version.to_s, shell_output("#{bin}/diffoci --version")
  end
end
