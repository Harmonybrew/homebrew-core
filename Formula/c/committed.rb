class Committed < Formula
  desc "Nitpicking commit history since beabf39"
  homepage "https://github.com/crate-ci/committed"
  url "https://github.com/crate-ci/committed/archive/refs/tags/v1.1.12.tar.gz"
  sha256 "790c3d3a4cd65c0587e0aa5cfeebf3ad648bc5476f7d8ba2960dee114a30c3a5"
  license any_of: ["Apache-2.0", "MIT"]
  head "https://github.com/crate-ci/committed.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "61c049d04080f63ffa2408601cce674fd083c152275f2b883d29153ac10b4e26"
  end

  depends_on "rust" => :build

  on_linux do
    depends_on "zlib-ng-compat"
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args(path: "crates/committed")
  end

  test do
    system "git", "init"
    system "git", "-c", "user.email=a@b.c", "-c", "user.name=t",
                  "commit", "--allow-empty", "-m", "bad message"
    output = shell_output("#{bin}/committed HEAD 2>&1", 1)
    assert_match "Subject", output
  end
end
