class BoreCli < Formula
  desc "Modern, simple TCP tunnel in Rust that exposes local ports to a remote server"
  homepage "https://github.com/ekzhang/bore"
  url "https://github.com/ekzhang/bore/archive/refs/tags/v0.6.0.tar.gz"
  sha256 "ab3175a6f304c7efdcacd0f6a0e4950f49eb31cb2a3ae9b4928c97ed8d03861c"
  license "MIT"
  head "https://github.com/ekzhang/bore.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "761db97c194fa80839b923d5e693518a913b3787ad52e306218c3e9828b6c38c"
  end

  depends_on "rust" => :build

  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  if OS.ohos?
    # OHOS is detected as target_env="ohos", which socket2 0.4.9 (pulled in by
    # the locked tokio 1.28.0) predates. Refresh the lock file to a tokio that
    # depends on a socket2 release with OHOS support.
    patch do
      file "Patches/bore-cli/0001-ohos-update-locked-tokio.patch"
    end
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    _, stdout, wait_thr = Open3.popen2("#{bin}/bore server")
    assert_match "server listening", stdout.gets("\n")

    assert_match version.to_s, shell_output("#{bin}/bore --version")
  ensure
    Process.kill("TERM", wait_thr.pid)
  end
end
