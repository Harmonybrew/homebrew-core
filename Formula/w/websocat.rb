class Websocat < Formula
  desc "Command-line client for WebSockets"
  homepage "https://github.com/vi/websocat"
  url "https://github.com/vi/websocat/archive/refs/tags/v1.14.1.tar.gz"
  sha256 "5c976c535800ca635b72839fe49d0fe4ad2479db8744c5a00f0cf911e4832e2d"
  license "MIT"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7901ddd09acd2d0380c11b4869372d1922006517f7f339b339c85258edcb4c11"
  end

  depends_on "pkgconf" => :build
  depends_on "rust" => :build

  on_linux do
    # Harmonybrew: OHOS builds keep openssl@3 to avoid changing the evaluated
    # dependencies/build behavior of the existing formula and bottle.
    depends_on "openssl@3" if OS.ohos?
    depends_on "openssl@4" unless OS.ohos?
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args(features: "ssl")
  end

  test do
    system bin/"websocat", "-t", "literal:qwe", "assert:qwe"
  end
end
