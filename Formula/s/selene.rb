class Selene < Formula
  desc "Blazing-fast modern Lua linter"
  homepage "https://kampfkarren.github.io/selene"
  url "https://github.com/Kampfkarren/selene/archive/refs/tags/0.32.0.tar.gz"
  sha256 "cd208a4b3bae38decc9c7bb797c19615caaecf67606b3e593ca60b64d3416cd5"
  license "MPL-2.0"
  head "https://github.com/Kampfkarren/selene.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "08adde09609e40076c0fb6ac2be5a00a54212abc0d4df464f330cce13194d280"
  end

  depends_on "rust" => :build

  if OS.ohos?
    # selene 0.32.0 pins libc 0.2.139, which has no OHOS support and fails to
    # compile on OHOS. libc 0.2.142 adds the target_env "ohos" definitions.
    patch do
      file "Patches/selene/0001-ohos-libc-0.2.142.patch"
    end
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args(path: "selene")
  end

  test do
    (testpath/"selene.toml").write("std = \"lua52\"")
    (testpath/"test.lua").write("print(1 / 0)")
    assert_match "warning[divide_by_zero]", shell_output("#{bin}/selene #{testpath}/test.lua", 1)
  end
end
