class Gurk < Formula
  desc "Signal Messenger client for terminal"
  homepage "https://github.com/boxdot/gurk-rs"
  url "https://github.com/boxdot/gurk-rs/archive/refs/tags/v0.11.0.tar.gz"
  sha256 "b5e5d40a03a9b96795c406824fabd9feed281e8a4d5b49235bd75f1d06edcc9f"
  license "AGPL-3.0-only"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "09732f028588c7dd99d6e2a5dec19f33600866e3a16399811b1a4c9d77275b54"
  end

  # OpenHarmony does not ship cmake, which aws-lc-sys needs for its build path.
  depends_on "cmake" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "protobuf" => :build
  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Superenv overrides the `-O0` that aws-lc-sys' CPU Jitter RNG needs, so
    # opt out of building that entropy source.
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?

    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/gurk --version")

    begin
      output_log = testpath/"output.log"
      pid = spawn bin/"gurk", "--relink", [:out, :err] => output_log.to_s
      sleep 2
      assert_match "Please enter your display name", output_log.read
    ensure
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
