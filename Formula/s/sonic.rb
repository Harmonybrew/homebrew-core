class Sonic < Formula
  desc "Fast, lightweight & schema-less search backend"
  homepage "https://github.com/valeriansaliou/sonic"
  url "https://github.com/valeriansaliou/sonic/archive/refs/tags/v1.10.2.tar.gz"
  sha256 "9cf63d9500286aeb77739e0ba441f0aeaf8fbaf8697fe93b2a7c4488285adc7f"
  license "MPL-2.0"
  revision 1

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "439d4f861a498786cce236f53eb874c901edd0415d890fea35b8c32f2fcbb18c"
  end

  depends_on "rust" => :build
  # muslext supplies qsort_r(3), which musl libc does not export.
  depends_on "muslext" if OS.ohos?

  uses_from_macos "llvm" => :build

  # `test do` block runs a local server
  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    if OS.ohos?
      # The bundled zstd C sources call qsort_r(3), which needs a declaration.
      ENV.append "CFLAGS", "-include muslext/qsort_r.h"
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      ENV.append "RUSTFLAGS", "-C link-arg=-Wl,--no-as-needed -C link-arg=-lmuslext"

      # The bundled jemalloc headers conflict with OHOS libc C++ exception specs.
      system "cargo", "install", *std_cargo_args(path: "server"),
             "--no-default-features", "--features", "tokenizer-chinese,stemming"
    else
      system "cargo", "install", *std_cargo_args(path: "server")
    end
    inreplace "config.cfg", "./", var/"sonic/"
    etc.install "config.cfg" => "sonic.cfg"
  end

  service do
    run [opt_bin/"sonic", "-c", etc/"sonic.cfg"]
    keep_alive true
    working_dir var
    log_path var/"log/sonic.log"
    error_log_path var/"log/sonic.log"
  end

  test do
    port = free_port

    cp etc/"sonic.cfg", testpath/"config.cfg"
    inreplace "config.cfg", "[::1]:1491", "0.0.0.0:#{port}"
    inreplace "config.cfg", "#{var}/sonic", "."

    pid = spawn bin/"sonic"
    sleep 10
    TCPSocket.open("localhost", port) do |sock|
      assert_match "CONNECTED", sock.gets
      sock.puts "START ingest SecretPassword"
      assert_match "STARTED ingest protocol(1)", sock.gets
      sock.puts 'PUSH messages user:0dcde3a6 conversation:71f3d63b "Hello world!"'
      assert_match "OK", sock.gets
      sock.puts "QUIT"
      assert_match "ENDED", sock.gets
    end
  ensure
    Process.kill "TERM", pid
    Process.wait pid
  end
end
