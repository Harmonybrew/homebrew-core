class Forgecode < Formula
  desc "AI-enhanced terminal development environment"
  homepage "https://forgecode.dev/"
  url "https://github.com/tailcallhq/forgecode/archive/refs/tags/v2.14.0.tar.gz"
  sha256 "4069a3db5bd21f24e7c215715aaa63c4fe55d6a317fe001cf3ba703053a227cb"
  license "Apache-2.0"
  head "https://github.com/tailcallhq/forgecode.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b9eacf35351ddbf9252756bad5a1ab66d42984feacd619b8a9c405de7a0b3b89"
  end

  depends_on "protobuf" => :build
  depends_on "rust" => :build

  if OS.ohos?
    # aws-lc-sys (pulled in by rustls) can only build through CMake on OHOS.
    depends_on "cmake" => :build
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    ENV["APP_VERSION"] = version.to_s

    if OS.ohos?
      # The bundled jitterentropy code requires -O0, which superenv overrides.
      ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1"
    end

    system "cargo", "install", *std_cargo_args(path: "crates/forge_main")
  end

  test do
    # forgecode is a TUI application
    assert_match version.to_s, shell_output("#{bin}/forge banner 2>&1")
  end
end
