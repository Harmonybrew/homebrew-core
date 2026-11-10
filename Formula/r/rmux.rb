class Rmux < Formula
  desc "Terminal multiplexer with a tmux-style CLI and daemon runtime"
  homepage "https://rmux.io"
  url "https://static.crates.io/crates/rmux/rmux-0.10.0.crate"
  sha256 "116b669b1cf4f994f6296a3aa5b329e14c6af26390d12ac0741e2aa31481b630"
  license any_of: ["MIT", "Apache-2.0"]
  revision 1

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e8404bf6c656a3af6327e52b4a23e6bb2ea44bd6385877120358b1331fc21dda"
  end

  depends_on "rust" => :build

  if OS.ohos?
    # std::os::unix::thread::JoinHandleExt::as_pthread_t() returns u64 on OHOS
    # while libc::pthread_t is *mut c_void, so pthread_kill() gets the wrong
    # argument type. Patch rmux-client to cast the thread id explicitly.
    resource "rmux-client" do
      url "https://static.crates.io/crates/rmux-client/rmux-client-0.10.0.crate"
      sha256 "a1b5d2ed91385f2ae22380599fc6332c5bbfb444ba88fdb379cd213017d4c03f"

      patch do
        file "Patches/rmux/rmux-client-0.10.0-ohos-pthread-t.patch"
      end
    end
  end

  def fetch
    if OS.ohos?
      # Stage the patched rmux-client crate and mount it as a path source via
      # [patch.crates-io], then re-resolve it here where network access is
      # still allowed so the offline build picks it up.
      resource("rmux-client").stage { (buildpath/"vendor/rmux-client").install Dir["*"] }
      File.write(buildpath/"Cargo.toml", <<~EOS, mode: "a")
        [patch.crates-io]
        rmux-client = { path = "vendor/rmux-client" }
      EOS
      system "cargo", "update", "--package", "rmux-client@0.10.0", "--precise", "0.10.0"
    end

    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
    man1.install "docs/man/rmux.1"
  end

  test do
    require "json"

    assert_match "rmux #{version}", shell_output("#{bin}/rmux -V")
    diagnostics = JSON.parse(shell_output("#{bin}/rmux diagnose --json"))
    assert_equal version.to_s, diagnostics.fetch("version")
  end
end
