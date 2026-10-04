class Forcecli < Formula
  desc "Command-line interface to Force.com"
  homepage "https://force-cli.herokuapp.com/"
  url "https://github.com/ForceCLI/force/archive/refs/tags/v1.13.0.tar.gz"
  sha256 "8ada253bbb81ca0d5d686964a0ba3418296473dc7e1c8e4f19a5f3df42fa1eb2"
  license "MIT"
  head "https://github.com/ForceCLI/force.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "013ea5ae4a4a9461dd198f90299ab306be38a71a1fecdb680b27c2bd01a67c9a"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(output: bin/"force")

    generate_completions_from_executable(bin/"force", shell_parameter_format: :cobra)
  end

  test do
    assert_match "ERROR: Please login before running this command.",
                 shell_output("#{bin}/force active 2>&1", 1)
  end
end
