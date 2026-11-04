class ElixirLs < Formula
  desc "Language Server and Debugger for Elixir"
  homepage "https://elixir-lsp.github.io/elixir-ls"
  url "https://github.com/elixir-lsp/elixir-ls/archive/refs/tags/v0.31.1.tar.gz"
  sha256 "915dcf461411bf5a1ff5a13639dee832616b9b11b6efe911a86927c3d1930b67"
  license "Apache-2.0"
  head "https://github.com/elixir-lsp/elixir-ls.git", branch: "master"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1057b4b4035d321323d777b531f691fe65b07b13fb4950c637f3318e3756f37e"
  end

  depends_on "elixir"

  def install
    ENV["MIX_ENV"] = "prod"

    if OS.ohos?
      # Erlang/OTP only probes a fixed list of Linux CA bundle paths, none of
      # which exist on OHOS, so point public_key at the system CA bundle.
      ohos_cacerts_config = libexec/"ohos-cacerts.config"
      ohos_cacerts_config.write <<~CONFIG
        [{public_key, [{cacerts_path, "/etc/ssl/certs/cacert.pem"}]}].
      CONFIG
      ENV["ERL_FLAGS"] = "-config #{ohos_cacerts_config}"
    end

    system "mix", "local.hex", "--force"
    system "mix", "local.rebar", "--force"
    system "mix", "deps.get"
    system "mix", "compile"
    system "mix", "elixir_ls.release2", "-o", libexec
    rm Dir[libexec/"*.bat"]

    if OS.ohos?
      # launch.sh starts Elixir several times (Mix.install and the server), so
      # export the public_key configuration for every invocation as well.
      inreplace libexec/"launch.sh", "#!/bin/sh\n",
                "#!/bin/sh\n\nexport ERL_FLAGS=\"-config #{libexec}/ohos-cacerts.config ${ERL_FLAGS:-}\"\n"
    end

    bin.install_symlink libexec/"language_server.sh" => "elixir-ls"
    bin.install_symlink libexec/"debug_adapter.sh" => "elixir-debug-adapter"
  end

  test do
    # Erlang/OTP only probes a fixed list of Linux CA bundle paths, none
    # of which exist on OHOS; use the system CA bundle configured above.
    if OS.ohos?
      ENV["ERL_FLAGS"] = "-config #{libexec}/ohos-cacerts.config"
    end

    system "mix", "local.hex", "--force"

    # Test language server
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
    input = "Content-Length: #{json.size}\r\n\r\n#{json}"
    output = pipe_output(bin/"elixir-ls", input, 0)
    assert_match(/^Content-Length: \d+/i, output)

    # Test debug adapter
    json = <<~JSON
      {
        "seq": 1,
        "type": "request",
        "command": "initialize",
        "arguments": {
          "threadId": 1
        }
      }
    JSON
    input = "Content-Length: #{json.size}\r\n\r\n#{json}"
    output = pipe_output(bin/"elixir-debug-adapter", input, 0)
    assert_match(/^Content-Length: \d+/i, output)
  end
end
