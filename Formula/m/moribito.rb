class Moribito < Formula
  desc "TUI for LDAP Viewing/Queries"
  homepage "https://ericschmar.github.io/moribito/"
  url "https://github.com/ericschmar/moribito/archive/refs/tags/v0.2.6.tar.gz"
  sha256 "7b07448c6f8f16121232c73f45d8c8c7b59e066f20a00850dde093e724cd98db"
  license "MIT"
  head "https://github.com/ericschmar/moribito.git", branch: "develop"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1c5a00df1be0d319ad0d3ac4c44f56127f16e7c6a9fed5169bebaf54235c1c58"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    ldflags = %W[
      -X github.com/ericschmar/moribito/internal/version.Version=#{version}
      -X github.com/ericschmar/moribito/internal/version.Commit=#{tap.user}
      -X github.com/ericschmar/moribito/internal/version.Date=#{time.iso8601}
    ]
    system "go", "build", *std_go_args(ldflags:), "./cmd/moribito"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/moribito --version")

    assert_match "Configuration file created", shell_output("#{bin}/moribito --create-config")
  end
end
