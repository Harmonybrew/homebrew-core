class Jless < Formula
  desc "Command-line pager for JSON data"
  homepage "https://jless.io/"
  url "https://github.com/PaulJuliusMartinez/jless/archive/refs/tags/v0.9.0.tar.gz"
  sha256 "43527a78ba2e5e43a7ebd8d0da8b5af17a72455c5f88b4d1134f34908a594239"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4d3d4644ef2ec9538c474e7fa147a383d03d7967edb39ae671dae2c2fe37b94f"
  end

  depends_on "rust" => :build

  uses_from_macos "python" => :build # for xcb < 0.10.0

  on_linux do
    depends_on "libxcb"
  end

  deny_network_access!

  if OS.ohos?
    # Update rustyline to a version whose libc/nix dependencies recognize target_env "ohos".
    patch do
      file "Patches/jless/0001-ohos-support.patch"
    end
  end

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    (testpath/"example.json").write('{"hello": "world"}')
    res, process = Open3.capture2("#{bin}/jless example.json")
    assert_equal("world", JSON.parse(res)["hello"])
    assert_equal(process.exitstatus, 0)
  end
end
