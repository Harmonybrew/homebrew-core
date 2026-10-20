class Redu < Formula
  desc "Ncdu for your restic repository"
  homepage "https://github.com/drdo/redu"
  url "https://github.com/drdo/redu/archive/refs/tags/v0.2.16.tar.gz"
  sha256 "106a0e93d2e3964f042afe46c7ec19286f40f27268b242c168811699d3d97475"
  license "MIT"
  head "https://github.com/drdo/redu.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "31849aa966a10bcc85ce6d336c917aeaf9d49d4720c7e3e82702f1eb0fe590d5"
  end

  depends_on "rust" => :build

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/redu --version")
    assert_match "Error: restic error", shell_output("#{bin}/redu --repo mock_repo mock_pw 2>&1", 1)
  end
end
