class Brush < Formula
  desc "Bourne RUsty SHell (command interpreter)"
  homepage "https://brush.sh"
  url "https://github.com/reubeno/brush/archive/refs/tags/brush-shell-v0.5.0.tar.gz"
  sha256 "c55a57d399112d5509b17518e756acb613886702bccfe9243ba2020a664fc066"
  license "MIT"
  head "https://github.com/reubeno/brush.git", branch: "main"

  livecheck do
    url :stable
    regex(/brush-shell[._-]v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e00104cee4a73c09a5a31e994e5772a9db38c2cf9a35450be4ebb85f3d10e382"
  end

  depends_on "rust" => :build
  def install
    system "cargo", "install", *std_cargo_args(path: "brush-shell")
  end

  test do
    assert_match "brush", shell_output("#{bin}/brush --version")
    assert_equal "homebrew", shell_output("#{bin}/brush -c 'echo homebrew'").chomp
  end
end
