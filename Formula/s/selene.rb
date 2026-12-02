class Selene < Formula
  desc "Blazing-fast modern Lua linter"
  homepage "https://kampfkarren.github.io/selene"
  url "https://github.com/Kampfkarren/selene/archive/refs/tags/0.33.0.tar.gz"
  sha256 "918ec607f0c11023139f67b4d96185233cfc23430841697db9f54c76ad8c9355"
  license "MPL-2.0"
  head "https://github.com/Kampfkarren/selene.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "16b0050c6ae2cf73fb657d54db40d6d52e2f78e83579a5389c82d8bb9df15499"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    if OS.ohos?
      system "cargo", "update", "--package", "libc", "--precise", "0.2.142"
    end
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
