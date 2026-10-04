class Chkbit < Formula
  desc "Check your files for data corruption"
  homepage "https://laktak.github.io/chkbit/"
  url "https://github.com/laktak/chkbit/archive/refs/tags/v6.6.0.tar.gz"
  sha256 "69a5c709d78604ed9d21b5439b2fbae96e21f729d7d36f417d50348dc9fdcc81"
  license "MIT"
  head "https://github.com/laktak/chkbit.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d28411639785290e2fa3c0a240b90f6237be939c6ba189e50d63c812072084c4"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(ldflags: "-X main.appVersion=#{version}"), "./cmd/chkbit"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/chkbit version").chomp
    system bin/"chkbit", "init", "split", testpath
    assert_path_exists testpath/".chkbit"
  end
end
