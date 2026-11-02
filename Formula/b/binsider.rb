class Binsider < Formula
  desc "Analyzes ELF binaries"
  homepage "https://binsider.dev/"
  url "https://github.com/orhun/binsider/archive/refs/tags/v0.3.2.tar.gz"
  sha256 "78d8ccb0497fd32bdd3c46d1ca6557725154af179021b30a00150e96e4ead8f8"
  license any_of: ["Apache-2.0", "MIT"]
  head "https://github.com/orhun/binsider.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "834f26e64643e008170aeef1f7ae01ee26f9c83d3aab31f77d2bb7ef806d800b"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # We pass this arg to disable the `dynamic-analysis` feature on macOS.
    # This feature is not supported on macOS and fails to compile.
    args = []
    args << "--no-default-features" if OS.mac?

    # The optional `dynamic-analysis` feature depends on lurk-cli's ptrace
    # register access via `nix::sys::ptrace::getregs`, which is not available
    # on OHOS, so build without the default features there as well.
    if OS.ohos?
      args << "--no-default-features"
    end

    system "cargo", "install", *args, *std_cargo_args
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/binsider -V")

    assert_match "Invalid Magic Bytes", shell_output("#{bin}/binsider #{test_fixtures("mach/a.out")} 2>&1", 1)

    require "pty"
    PTY.spawn("#{bin}/binsider #{test_fixtures("elf/hello")} | tee #{testpath}/out.log") do |r, w, pid|
      r.winsize = [80, 43]
      sleep 5
      w.write "q"
      r.read if OS.mac?
      Process.wait(pid)
    end
    assert_match "/lib64/ld-linux-x86-64.so.2", File.read("out.log")
  end
end
