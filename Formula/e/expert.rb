class Expert < Formula
  desc "Official Elixir Language Server Protocol implementation"
  homepage "https://expert-lsp.org"
  url "https://github.com/expert-lsp/expert/archive/refs/tags/v0.2.7.tar.gz"
  sha256 "742f0253518a956be95d612181f7925cd125c894d8969f713fc80471c6c81bf6"
  license "Apache-2.0"
  head "https://github.com/expert-lsp/expert.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b1431651248a73d72df3e3bbc917506371475c081c41805771a91c9ae57458b2"
  end

  depends_on "elixir" => :build
  depends_on "erlang" => :build
  depends_on "just" => :build
  depends_on "openssl@4"

  uses_from_macos "ncurses"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  deny_network_access!

  def fetch
    # Erlang/OTP only probes a fixed list of Linux CA bundle paths, none of
    # which exist on OHOS, so point public_key at the system CA bundle.
    if OS.ohos?
      ENV["ELIXIR_ERL_OPTIONS"] =
        "-public_key cacerts_path \"/etc/ssl/certs/cacert.pem\""
    end

    system "mix", "local.hex", "--force", "--if-missing"
    system "mix", "local.rebar", "--force", "--if-missing"
    system "just", "deps"
  end

  def install
    ENV["MIX_OS_CONCURRENCY_LOCK"] = "0"
    system "just", "install", "--prefix=#{prefix}"

    # Use the OpenHarmony system CA bundle instead of any bundled copy.
    if OS.ohos?
      libexec.glob("expert/lib/*/priv/engine_source/apps/engine/deps/castore/priv/cacerts.pem").each do |cacerts|
        rm cacerts
        cacerts.make_relative_symlink Pathname("/etc/ssl/certs/cacert.pem")
      end
    end
  end

  test do
    require "open3"

    json = <<~JSON
      {
        "jsonrpc": "2.0",
        "id": 1,
        "method": "initialize",
        "params": {
          "rootUri": null,
          "capabilities": {}
        }
      }
    JSON

    Open3.popen3(bin/"expert", "--stdio") do |stdin, stdout|
      stdin.write "Content-Length: #{json.size}\r\n\r\n#{json}"
      assert_match(/^Content-Length: \d+/i, stdout.readline)
    end
  end
end
