class Jaq < Formula
  desc "JQ clone focussed on correctness, speed, and simplicity"
  homepage "https://github.com/01mf02/jaq"
  url "https://github.com/01mf02/jaq/archive/refs/tags/v3.1.2.tar.gz"
  sha256 "54ac66fac30a1d28c54f19716215cf4256877c69964c1c0150c3976bde618b93"
  license "MIT"
  head "https://github.com/01mf02/jaq.git", branch: "main"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f30b76e62c1578ea44d2c45f8b6e64554551c801a369bb702bd30c1dee12bbfb"
  end

  depends_on "rust" => :build

  if OS.ohos?
    # jaq's readline dependency pulls in nix 0.27.1. nix assumes a glibc-style
    # libc whenever target_env is not "musl", but OHOS uses a musl-derived libc
    # with target_env "ohos", so backport the musl code paths for OHOS.
    resource "nix" do
      url "https://static.crates.io/crates/nix/nix-0.27.1.crate"
      sha256 "2eb04e9c688eff1c89d72b407f168cf79bb9e867a9d3323ed6c01519eb9cc053"

      patch do
        file "Patches/jaq/0001-ohos-nix-musl-compat.patch"
      end
    end
  end

  conflicts_with "json2tsv", because: "both install `jaq` binaries"

  deny_network_access!

  def fetch
    if OS.ohos?
      # Mount the patched nix crate as a path source, then refresh Cargo.lock
      # while network access is still permitted; the build itself is offline.
      resource("nix").stage { (buildpath/"vendor/nix").install Dir["*"] }
      File.write(buildpath/"Cargo.toml", <<~EOS, mode: "a")
        [patch.crates-io]
        nix = { path = "vendor/nix" }
      EOS
      system "cargo", "update", "--package", "nix@0.27.1", "--precise", "0.27.1"
    end

    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args(path: "jaq")
  end

  test do
    assert_match "1", pipe_output("#{bin}/jaq '.a'", '{"a": 1, "b": 2}', 0)
    assert_match "2.5", pipe_output("#{bin}/jaq -s 'add / length'", "1 2 3 4", 0)
  end
end
