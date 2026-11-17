class Goat < Formula
  desc "General purpose AT Protocol CLI in Go"
  homepage "https://github.com/bluesky-social/goat"
  url "https://github.com/bluesky-social/goat/archive/refs/tags/v0.2.9.tar.gz"
  sha256 "4bb6694de3b5621de3b6cc309671ebe3366cc68eea77b58b7118954cb974f863"
  license any_of: ["MIT", "Apache-2.0"]

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8937af8012e7d6f23221c3b3d35e8e9d4d0fb4394974d56e699bf87d40099f77"
  end

  depends_on "go" => :build

  allow_network_access! :test

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(ldflags: :goreleaser)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/goat --version")

    output = shell_output("#{bin}/goat get at://atproto.com/app.bsky.actor.profile/self")
    assert_match "\"$type\": \"app.bsky.actor.profile\"", output
    assert_match "\"displayName\": \"AT Protocol Developers\"", output
  end
end
