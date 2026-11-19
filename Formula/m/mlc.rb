class Mlc < Formula
  desc "Check for broken links in markup files"
  homepage "https://github.com/becheran/mlc"
  url "https://github.com/becheran/mlc/archive/refs/tags/v2.tar.gz"
  sha256 "dd0f50e003166ea9bf4bcb24df2e4d5b79f3a182aedb89f67c4dd01c4fd6577a"
  license "MIT"
  head "https://github.com/becheran/mlc.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c6c06b4e3c89870982fd1a510c845da677c6e1abd58db3b260c0a7457bbcf5b0"
  end

  # HarmonyOS: the OHOS build environment doesn't provide cmake, which the
  # aws-lc-sys build path requires (upstream images have it preinstalled).
  depends_on "cmake" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "rust" => :build

  on_linux do
    depends_on "openssl@4"
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Explicitly set linker to avoid Cargo defaulting to
    # incorrect or outdated linker (e.g. x86_64-apple-darwin14-clang)
    ENV.append_to_rustflags "-C linker=#{ENV.cc}"

    # reqwest 0.13 pulls in rustls, whose default crypto provider is aws-lc-rs.
    # aws-lc-sys builds only through CMake, and its vendored jitterentropy
    # requires -O0, which the compiler shim overrides; opt out instead.
    # HarmonyOS: only the OHOS superenv shim overrides `-O0`.
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?

    ENV["OPENSSL_DIR"] = formula_opt_prefix("openssl@4")

    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/mlc --version")

    (testpath/"test.md").write <<~MARKDOWN
      This link is valid: [test2](test2.md)
    MARKDOWN

    (testpath/"test2.md").write <<~MARKDOWN
      This link is not valid: [test3](test3.md)
    MARKDOWN

    assert_match(/OK\s+1\nSkipped\s+0\nWarnings\s+0\nErrors\s+0/, shell_output("#{bin}/mlc #{testpath}/test.md"))
    assert_match(/OK\s+1\nSkipped\s+0\nWarnings\s+0\nErrors\s+1/, shell_output("#{bin}/mlc .", 1))
  end
end
