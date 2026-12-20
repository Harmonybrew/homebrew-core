class Ahoy < Formula
  desc "Creates self documenting CLI programs from commands in YAML files"
  homepage "https://ahoy-cli.github.io/"
  url "https://github.com/ahoy-cli/ahoy/archive/refs/tags/v3.1.0.tar.gz"
  sha256 "d61d685c5a45d5a832f59e83888aa8976128ddd65ca32e9edff6c35b53fbf9d2"
  license "MIT"
  head "https://github.com/ahoy-cli/ahoy.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "46272ef6bff94ee5aa7032e7030568bb515a8586534b254382a8adf438b729ab"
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
