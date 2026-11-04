class Rubyfmt < Formula
  desc "Ruby autoformatter"
  homepage "https://github.com/fables-tales/rubyfmt"
  url "https://github.com/fables-tales/rubyfmt/archive/refs/tags/v0.14.1.tar.gz"
  sha256 "e008e4ae58680ea884c525eda0df6f70f4e8629182f0808835cb4666114e3de9"
  license "MIT"
  head "https://github.com/fables-tales/rubyfmt.git", branch: "trunk"

  # Upstream creates releases that use a stable tag (e.g., `v1.2.3`) but are
  # labeled as "pre-release" on GitHub before the version is released, so it's
  # necessary to use the `GithubLatest` strategy.
  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "67d2fcc52482be999b088d41d126c4408547518168d404302e0cf80b54bb0bfd"
  end

  depends_on "rust" => :build
  uses_from_macos "llvm" => :build # for libclang to build ruby-prism-sys

  if OS.ohos?
    # OHOS is musl-based but reports target_env = "ohos", so the bundled
    # jemalloc configure cannot recognize the target tuple. Use the system
    # allocator instead, matching the existing aarch64-musl behaviour.
    patch do
      file "Patches/rubyfmt/0001-ohos-disable-jemalloc.patch"
    end
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
    bin.install bin/"rubyfmt-main" => "rubyfmt"
  end

  test do
    (testpath/"test.rb").write <<~RUBY
      def foo; 42; end
    RUBY
    expected = <<~RUBY
      def foo
        42
      end
    RUBY
    assert_equal expected, shell_output("#{bin}/rubyfmt -- #{testpath}/test.rb")
  end
end
