class Clive < Formula
  desc "Automates terminal operations"
  homepage "https://github.com/koki-develop/clive"
  url "https://github.com/koki-develop/clive/archive/refs/tags/v0.12.18.tar.gz"
  sha256 "9bd82d738d36e1198959ffbf31fa7525f17e9210aca5005774729dcece03d026"
  license "MIT"
  head "https://github.com/koki-develop/clive.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d38e511b773c19a5307400b3ee23dd9fe5b414686e2bbfe9c79bdddef791ad20"
  end

  depends_on "go" => :build
  depends_on "ttyd"

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(ldflags: "-X github.com/koki-develop/clive/cmd.version=v#{version}")
    generate_completions_from_executable(bin/"clive", shell_parameter_format: :cobra)
  end

  test do
    system bin/"clive", "init"
    assert_path_exists testpath/"clive.yml"

    system bin/"clive", "validate"
    assert_match version.to_s, shell_output("#{bin}/clive --version")
  end
end
