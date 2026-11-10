class Rathole < Formula
  desc "Reverse proxy for NAT traversal"
  homepage "https://github.com/rathole-org/rathole"
  url "https://github.com/rathole-org/rathole/archive/refs/tags/v0.5.0.tar.gz"
  sha256 "c8698dc507c4c2f7e0032be24cac42dd6656ac1c52269875d17957001aa2de41"
  license "Apache-2.0"
  revision 2

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4fefa2ca08809ae26541d004b88f7870f1a3bae8b906c87ad54545f7cc7176b0"
  end

  depends_on "pkgconf" => :build
  depends_on "rust" => :build

  on_linux do
    depends_on "openssl@3"
  end

  # rust 1.80 build patch
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/1cf441a0/Patches/rathole/rust-1.80.patch"
    sha256 "deca6178df16517f752c309f6290678cbddb24cd3839057f746d0817405965f9"
    type :unofficial
    resolves "https://github.com/rathole-org/rathole/issues/380"
  end

  if OS.ohos?
    # rathole's dependency graph builds socket2 0.4.9 (direct dependency) and
    # socket2 0.5.4 (through tokio). Neither version lists target_env = "ohos"
    # in the IovLen c_int cfg arm, so IovLen is undefined on OHOS. Patch both
    # crates the same way the musl environment is handled.
    resource "socket2-0.4.9" do
      url "https://static.crates.io/crates/socket2/socket2-0.4.9.crate"
      sha256 "64a4a911eed85daf18834cfaa86a79b7d266ff93ff5ba14005426219480ed662"

      patch do
        file "Patches/rathole/socket2-0.4.9-ohos.patch"
      end
    end

    resource "socket2-0.5.4" do
      url "https://static.crates.io/crates/socket2/socket2-0.5.4.crate"
      sha256 "4031e820eb552adee9295814c0ced9e5cf38ddf1e8b7d566d6de8e2538ea989e"

      patch do
        file "Patches/rathole/socket2-0.5.4-ohos.patch"
      end
    end
  end

  def fetch
    if OS.ohos?
      # Stage the patched socket2 crates and mount them as path sources via
      # [patch.crates-io], then re-resolve them here where network access is
      # still allowed so the offline build picks them up.
      resource("socket2-0.4.9").stage { (buildpath/"vendor/socket2-0.4.9").install Dir["*"] }
      resource("socket2-0.5.4").stage { (buildpath/"vendor/socket2-0.5.4").install Dir["*"] }
      File.write(buildpath/"Cargo.toml", <<~EOS, mode: "a")
        [patch.crates-io]
        socket2-04 = { path = "vendor/socket2-0.4.9", package = "socket2" }
        socket2-05 = { path = "vendor/socket2-0.5.4", package = "socket2" }
      EOS
      system "cargo", "update", "--package", "socket2@0.4.9", "--precise", "0.4.9"
      system "cargo", "update", "--package", "socket2@0.5.4", "--precise", "0.5.4"
    end

    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  service do
    run [opt_bin/"rathole", "#{etc}/rathole/rathole.toml"]
    keep_alive true
    log_path var/"log/rathole.log"
    error_log_path var/"log/rathole.log"
  end

  test do
    bind_port = free_port
    service_port = free_port

    (testpath/"rathole.toml").write <<~TOML
      [server]
      bind_addr = "127.0.0.1:#{bind_port}"#{" "}
      default_token = "1234"#{" "}

      [server.services.foo]
      bind_addr = "127.0.0.1:#{service_port}"
    TOML

    if OS.ohos?
      # rathole logs its startup lines from two concurrent tasks, so match the whole log, not just the first line.
      log = testpath/"rathole.log"
      fork do
        exec bin/"rathole", "-s", testpath/"rathole.toml", out: log.to_s
      end
      sleep 5

      output = log.read
    else
      read, write = IO.pipe
      fork do
        exec bin/"rathole", "-s", testpath/"rathole.toml", out: write
      end
      sleep 5

      output = read.gets
    end
    assert_match(/Listening at 127.0.0.1:#{bind_port}/i, output)

    assert_match(/Build Version:\s*#{version}/, shell_output("#{bin}/rathole --version"))
  end
end
