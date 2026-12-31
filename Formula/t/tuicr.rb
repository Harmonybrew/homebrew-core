class Tuicr < Formula
  desc "Code review TUI with vim keybindings"
  homepage "https://tuicr.dev/"
  url "https://github.com/agavra/tuicr/archive/refs/tags/v0.31.0.tar.gz"
  sha256 "5f0e9873d950d749ef6e5ac01a64736f81642d1fbd36a2c4d40941885a5621e0"
  license "MIT"
  revision 1
  head "https://github.com/agavra/tuicr.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1b4abcaee58227f7038c622f36e880f0049d6722552988366da146a9195dc4cf"
  end

  # OpenHarmony: aws-lc-sys (pulled in through rustls) only builds through
  # CMake, which the OHOS build environment does not provide.
  depends_on "cmake" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on "libgit2"

  # Support libgit2 2.0
  patch do
    url "https://github.com/agavra/tuicr/commit/80dab2f9c296bd56db2ce38a537f31f9662adda8.patch?full_index=1"
    sha256 "77c0dbc8fe8fb78a15ceb6ef475d55811cf48d7a44ef25fc55c80514527c3830"
    type :unofficial
    resolves "https://github.com/agavra/tuicr/pull/1121"
  end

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
    system "git", "init"
    system "git", "config", "user.name", "test"
    system "git", "config", "user.email", "test@example.com"
    (testpath/"test.txt").write("hello world\n")
    system "git", "add", "test.txt"
    system "git", "commit", "-m", "Initial commit"

    assert_equal "[]\n", shell_output("#{bin}/tuicr review list --all")
  end
end
