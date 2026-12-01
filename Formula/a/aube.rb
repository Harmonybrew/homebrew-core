class Aube < Formula
  desc "Fast Node.js package manager"
  homepage "https://aube.en.dev"
  url "https://github.com/jdx/aube/archive/refs/tags/v2.11.1.tar.gz"
  sha256 "c537f4919fb6f11bfc591fa73c85c0666d377bfeb179ecc958232d347cc2a1e8"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "9b67d0db30ecadf111c56391e38f66fd570f767c3b7804bccdf7cd9705246b42"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on "usage" => :build
  depends_on "node" => :test

  depends_on "zstd" if OS.ohos?

  if OS.ohos?
    patch do
      file "Patches/aube/0001-ohos-compression-ficlone-ioctl.patch"
    end
  end

  # Test installs a package from the npm registry
  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # OHOS superenv forces optimization, which breaks the -O0 requirement of
    # aws-lc-sys's vendored CPU jitter entropy collector. Use the OS entropy
    # source instead; this affects only OHOS builds.
    ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1" if OS.ohos?
    # zstd-sys' bundled cover.c calls glibc qsort_r; use the brewed zstd,
    # whose formula already provides the OHOS-compatible implementation.
    ENV["ZSTD_SYS_USE_PKG_CONFIG"] = "1" if OS.ohos?

    system "cargo", "install", *std_cargo_args(path: "crates/aube")
    generate_completions_from_executable(bin/"aube", "completion")
  end

  test do
    system bin/"aube", "init", "--bare"
    system bin/"aube", "add", "cowsay"
    assert_path_exists testpath/"node_modules/cowsay"
    assert_match "< moo >", shell_output("#{bin}/aubx cowsay moo")
  end
end
