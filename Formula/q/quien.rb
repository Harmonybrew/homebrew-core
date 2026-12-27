class Quien < Formula
  desc "Better WHOIS and domain intelligence toolkit"
  homepage "https://benword.com/quien-a-better-whois-and-domain-intelligence-toolkit"
  url "https://github.com/retlehs/quien/archive/refs/tags/v0.13.0.tar.gz"
  sha256 "ca10f41cbd739e1b49ada0f5a7f913e245a311496e046d7061e8de28cab46f64"
  license "MIT"

  bottle do
    rebuild 2
    sha256 cellar: :any_skip_relocation, arm64_ohos: "002071874ab475ff6d2ecfa08b8b0634b4e2194bc7a9aa9c272b4848edc655b7"
  end

  depends_on "go" => :build

  allow_network_access! :test

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(ldflags: :goreleaser)
    generate_completions_from_executable(bin/"quien", shell_parameter_format: :cobra)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/quien --version")
    assert_match "MarkMonitor", shell_output("#{bin}/quien whois google.com")
    assert_match "Google Trust Services", shell_output("#{bin}/quien tls google.com")
  end
end
