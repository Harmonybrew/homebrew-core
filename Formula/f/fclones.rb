class Fclones < Formula
  desc "Efficient Duplicate File Finder"
  homepage "https://github.com/pkolaczk/fclones"
  url "https://github.com/pkolaczk/fclones/archive/refs/tags/v0.35.0.tar.gz"
  sha256 "9d8bb36076190f799f01470f80e64c6a1f15f0d938793f8f607a2544cdd6115a"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "26838ee3c142397c2d6346d44644dd5c9992a83722ba67a28e07a324f93b5252"
  end

  depends_on "rust" => :build

  deny_network_access!

  if OS.ohos?
    # nix < 0.29 treats OHOS as glibc and needs libc items OHOS does not
    # provide (O_FSYNC, __fsword_t, ST_RELATIME, XFS_SUPER_MAGIC). Raise the
    # manifest requirement, then let Cargo regenerate the lock.
    patch do
      file "Patches/fclones/0001-use-nix-with-ohos-support.patch"
    end

    # OHOS reports target_env = "ohos"; libc's ioctl request type is c_int,
    # while nix's request_code_write! macro returns u64.
    patch do
      file "Patches/fclones/0002-ohos-ioctl-request.patch"
    end
  end

  def fetch
    if OS.ohos?
      system "cargo", "update", "--package", "nix", "--precise", "0.29.0"
    end
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args(path: "fclones")
  end

  test do
    (testpath/"foo1.txt").write "foo"
    (testpath/"foo2.txt").write "foo"
    (testpath/"foo3.txt").write "foo"
    (testpath/"bar1.txt").write "bar"
    (testpath/"bar2.txt").write "bar"
    output = shell_output("#{bin}/fclones group #{testpath}")
    assert_match "Redundant: 9 B (9 B) in 3 files", output
    assert_match "2c28c7a023ea186855cfa528bb7e70a9", output
    assert_match "e7c4901ca83ec8cb7e41399ff071aa16", output
  end
end
