class Ahoy < Formula
  desc "Creates self documenting CLI programs from commands in YAML files"
  homepage "https://ahoy-cli.github.io/"
  url "https://github.com/ahoy-cli/ahoy/archive/refs/tags/v3.0.2.tar.gz"
  sha256 "28a4a005126c797411b269fd873cb9c8c3a15eb47cdc63608be0d904fb9c4f23"
  license "MIT"
  head "https://github.com/ahoy-cli/ahoy.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "fec1a388f9c85c0d1e5709ac8f0205ead4341b3f39c9bb09665cdd7cf92c7409"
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
