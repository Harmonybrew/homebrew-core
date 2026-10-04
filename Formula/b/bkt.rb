class Bkt < Formula
  desc "CLI utility for caching the output of subprocesses"
  # Original homepage `https://www.bkt.rs` is down
  homepage "https://github.com/dimo414/bkt"
  url "https://github.com/dimo414/bkt/archive/refs/tags/0.8.2.tar.gz"
  sha256 "d9128a13070ebc564bcc70210062bdd60eb757fd0f5d075c50e9aa7f714c6562"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "eaa3050034363ec80cdd96efc9e12f2b9fc4a1a6f688e3526927535ef6208d12"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    # Make sure date output is cached between runs
    output1 = shell_output("#{bin}/bkt --ttl=1m -- date +%s.%N")
    sleep(1)
    assert_equal output1, shell_output("#{bin}/bkt --ttl=1m -- date +%s.%N")
  end
end
