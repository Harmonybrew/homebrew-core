class Ahoy < Formula
  desc "Creates self documenting CLI programs from commands in YAML files"
  homepage "https://ahoy-cli.github.io/"
  url "https://github.com/ahoy-cli/ahoy/archive/refs/tags/v3.1.0.tar.gz"
  sha256 "d61d685c5a45d5a832f59e83888aa8976128ddd65ca32e9edff6c35b53fbf9d2"
  license "MIT"
  head "https://github.com/ahoy-cli/ahoy.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "092ec345b3868f3944d30c29d0d3b1ba2feebd7d5a710bf2c782c0ba77ee377c"
  end

  depends_on "go" => :build

  deny_network_access!

  def install
    cd "v2" do
      system "go", "build", *std_go_args(ldflags: "-X main.version=#{version}-homebrew")
    end
  end

  test do
    (testpath/".ahoy.yml").write <<~YAML
      ahoyapi: v2
      commands:
        hello:
          cmd: echo "Hello Homebrew!"
    YAML
    assert_equal "Hello Homebrew!\n", shell_output("#{bin}/ahoy hello")

    assert_equal "#{version}-homebrew", shell_output("#{bin}/ahoy --version").strip
  end
end
