class Dockerfmt < Formula
  desc "Dockerfile format and parser. a modern dockfmt"
  homepage "https://github.com/reteps/dockerfmt"
  url "https://github.com/reteps/dockerfmt/archive/refs/tags/v1.0.0.tar.gz"
  sha256 "3bbed8d06a049bac352cbb06b7a369439578896f63a6995d1ac6b52c7b7fed52"
  license "MIT"
  head "https://github.com/reteps/dockerfmt.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0c0de5b7217bb6b802ceb005ab7193d45237fd0d990e8d36c3d5a1f6aa8be5d1"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(ldflags: "-X github.com/reteps/dockerfmt/cmd.Version=#{version}")
    generate_completions_from_executable(bin/"dockerfmt", shell_parameter_format: :cobra)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/dockerfmt version")

    (testpath/"Dockerfile").write <<~DOCKERFILE
      from alpine:latest
      run   echo hi
    DOCKERFILE

    shell_output("#{bin}/dockerfmt --check Dockerfile", 1)
    system bin/"dockerfmt", "--write", "Dockerfile"
    assert_equal "FROM alpine:latest\nRUN echo hi\n", (testpath/"Dockerfile").read
    system bin/"dockerfmt", "--check", "Dockerfile"
  end
end
