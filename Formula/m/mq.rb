class Mq < Formula
  desc "Jq-like command-line tool for markdown processing"
  homepage "https://mqlang.org/"
  license "MIT"
  head "https://github.com/harehare/mq.git", branch: "main"

  stable do
    url "https://github.com/harehare/mq/archive/refs/tags/v0.12.0.tar.gz"
    sha256 "35c0fcbc7115fabb9f04fb80eb04fd40027e7a6b16aa49c77e0d94caca65a55f"

    # Update `Cargo.lock` file
    patch do
      url "https://github.com/harehare/mq/commit/0d7114b051c33e6126a685a188f465c3fb9d21c2.patch?full_index=1"
      sha256 "70a51126b53378896716041f09c866204e2bd9dbdbd3e1070e5340a17cf4b866"
      type :backport
      resolves "https://github.com/harehare/mq/pull/3282"
    end
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ca0ac6fc557d365e9b6e2828dbb5c153e2cc29b4e27655e3e7ff389929f64d3b"
  end

  # OpenHarmony's build environment does not provide cmake, which the
  # aws-lc-sys build path requires.
  depends_on "cmake" => :build if OS.ohos?
  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Work around superenv breaking aws-lc-sys `-O0` needed to build CPU Jitter RNG
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?

    system "cargo", "install", *std_cargo_args(path: "crates/mq-run")
    system "cargo", "install", *std_cargo_args(path: "crates/mq-lsp")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/mq --version")

    (testpath/"test.md").write("# Hello World\n\nThis is a test.")
    output = shell_output("#{bin}/mq '.h' #{testpath}/test.md")
    assert_equal "# Hello World\n", output
  end
end
