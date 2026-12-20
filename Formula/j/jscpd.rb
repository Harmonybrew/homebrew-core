class Jscpd < Formula
  desc "Copy/paste detector for programming source code"
  homepage "https://jscpd.dev/"
  url "https://github.com/kucherenko/jscpd/archive/refs/tags/v5.4.4.tar.gz"
  sha256 "774201dbf5df9e266a0d19a334f9daa8f4750fe52fd92301872d1890c6996556"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "26b72b81797aad27ffc42bb6a7918661c197d151f7caddbe0e375f8312c75776"
  end

  # aws-lc-sys, pulled in by ureq's TLS stack, requires CMake at build time.
  depends_on "cmake" => :build if OS.ohos?
  depends_on "rust" => :build
  # muslext supplies pthread_setaffinity_np, which musl libc does not declare.
  depends_on "muslext" if OS.ohos?

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args, "--manifest-path", "rust/Cargo.toml"
  end

  def install
    # candle-core calls pthread_setaffinity_np when pinning its rayon workers.
    ENV.append "RUSTFLAGS", "-C link-arg=-Wl,--no-as-needed -C link-arg=-lmuslext" if OS.ohos?
    # Work around superenv breaking the -O0 aws-lc-sys needs for CPU Jitter RNG.
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?
    system "cargo", "install", *std_cargo_args(path: "rust/crates/cpd")
  end

  test do
    test_file = testpath/"test.js"
    test_file2 = testpath/"test2.js"
    test_file.write <<~JAVASCRIPT
      console.log("Hello, world!");
    JAVASCRIPT
    test_file2.write <<~JAVASCRIPT
      console.log("Hello, brewtest!");
    JAVASCRIPT

    output = shell_output("#{bin}/jscpd --min-lines 1 #{testpath}/*.js 2>&1")
    assert_match "Found 0 clones", output

    assert_match version.to_s, shell_output("#{bin}/jscpd --version")
  end
end
