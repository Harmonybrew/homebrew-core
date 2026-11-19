class Aube < Formula
  desc "Fast Node.js package manager"
  homepage "https://aube.en.dev"
  url "https://github.com/jdx/aube/archive/refs/tags/v2.10.1.tar.gz"
  sha256 "72c07145c40fe69f40d7758644b50788a09426ae524c43a5aef3b16ead3b4bc8"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e89e2049f2726a3c6470047f8ed1bee78b4103ef0ca42047deb19d482308f9fc"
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
