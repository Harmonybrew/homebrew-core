class Nullclaw < Formula
  desc "Tiny autonomous AI assistant infrastructure written in Zig"
  homepage "https://nullclaw.io"
  url "https://github.com/nullclaw/nullclaw/releases/download/v2026.5.29/nullclaw-source-v2026.5.29.tar.gz"
  sha256 "2298642ab72ff9abec32b55d5927fbf67cae4f80140aaa942a23d55be964792a"
  license "MIT"
  head "https://github.com/nullclaw/nullclaw.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "dd070442fec6f53ce0b6de8171653d391671ba67bf657945cf2699f57b1356eb"
  end

  depends_on "zig@0.16" => :build

  deny_network_access!

  def fetch
    system "zig", "build", "--fetch"
  end

  def install
    args = ["-Dversion=#{version}"]
    system "zig", "build", *args, *std_zig_args
  end

  service do
    run [opt_bin/"nullclaw", "daemon"]
    keep_alive true
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/nullclaw --version")

    output = shell_output("#{bin}/nullclaw status 2>&1")
    assert_match "nullclaw Status", output
  end
end
