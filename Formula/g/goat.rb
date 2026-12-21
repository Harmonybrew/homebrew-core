class Goat < Formula
  desc "General purpose AT Protocol CLI in Go"
  homepage "https://github.com/bluesky-social/goat"
  url "https://github.com/bluesky-social/goat/archive/refs/tags/v0.2.11.tar.gz"
  sha256 "b0eff04c3e9073596d34c8ba2be88e9a4397aeb831ec15aec6610ffec31a6cf0"
  license any_of: ["MIT", "Apache-2.0"]

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "356136049f85a04931b742785490fe926cac198a098c5b8639738a98cc72d8c8"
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
