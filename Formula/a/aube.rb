class Aube < Formula
  desc "Fast Node.js package manager"
  homepage "https://aube.en.dev"
  url "https://github.com/jdx/aube/archive/refs/tags/v2.10.0.tar.gz"
  sha256 "79b96e141c55cc859e3bd0210da14493f2a112188fcf5d17d0b83c8c869c816c"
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
      file "Patches/aube/0002-ohos-cargo-patch-decmpfs.patch"
    end
  end

  resource "decmpfs" do
    url "https://static.crates.io/crates/decmpfs/decmpfs-0.1.5.crate"
    sha256 "c578d5a4766403b66897832d7cea401ab57d45e5b7a1e4f515d9c6ce0b74409e"

    patch do
      file "Patches/aube/0001-ohos-decmpfs-target-env.patch"
    end
  end

  # Test installs a package from the npm registry
  allow_network_access! :test

  def fetch
    if OS.ohos?
      resource("decmpfs").stage do
        (buildpath/"decmpfs").install Dir["*"]
      end
      system "cargo", "update", "--package", "decmpfs"
    end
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
