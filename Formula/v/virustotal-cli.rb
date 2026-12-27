class VirustotalCli < Formula
  desc "Command-line interface for VirusTotal"
  homepage "https://virustotal.github.io/vt-cli/"
  url "https://github.com/VirusTotal/vt-cli/archive/refs/tags/1.4.0.tar.gz"
  sha256 "bd56f13a506a40e1f6786f2c1f545e362c4b91da417b374b50e5561499996b3f"
  license "Apache-2.0"

  # Upstream creates releases that use a stable tag (e.g., `v1.2.3`) but are
  # labeled as "pre-release" on GitHub before the version is released, so it's
  # necessary to use the `GithubLatest` strategy.
  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "41efc043c27234e10c12db4aef74342b4b4420a1b1728395537686f498745b87"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(ldflags: "-X cmd.Version=#{version}", output: bin/"vt"), "./vt"

    generate_completions_from_executable(bin/"vt", "completion")
  end

  test do
    output = shell_output("#{bin}/vt url #{homepage} 2>&1", 1)
    assert_match "Error: An API key is needed", output
  end
end
