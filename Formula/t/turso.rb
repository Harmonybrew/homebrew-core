class Turso < Formula
  desc "Interactive SQL shell for Turso"
  homepage "https://github.com/tursodatabase/turso"
  url "https://github.com/tursodatabase/turso/archive/refs/tags/v0.8.3.tar.gz"
  sha256 "18912d5142b3d4abe29aeeb771ccbbdb4c819105627833d2232d746013d9cd0a"
  license "MIT"
  head "https://github.com/tursodatabase/turso.git", branch: "main"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4130b51cc17a32a51c609fd63188f8b4288bfea5e99843a1530d10ad1e7c681b"
  end

  depends_on "rust" => :build
  uses_from_macos "sqlite" => :test

  if OS.ohos?
    # simsimd's AArch64 SIMD code does not build with the OHOS clang
    # toolchain; the feature is optional and Turso has scalar fallbacks.
    patch do
      file "Patches/turso/0001-ohos-disable-simd.patch"
    end
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    if OS.ohos?
      # nix 0.29.0 predates target_env="ohos" and selects the wrong ioctl
      # request type, which breaks rustyline's ioctl_read_bad! macro. Patch the
      # source extracted by cargo fetch; the guard avoids patching it twice.
      cargo_home = ENV["CARGO_HOME"] || (HOMEBREW_CACHE/"cargo_cache")
      nix = Pathname.glob("#{cargo_home}/registry/src/*/nix-0.29.0").first
      raise "nix 0.29.0 source not found in the cargo cache" if nix.nil?

      ioctl = nix/"src/sys/ioctl/linux.rs"
      unless ioctl.read.include?('target_env = "ohos"')
        system "patch", "-p1", "-d", nix,
               "-i", tap.path/"Patches/turso/0002-ohos-nix-ioctl.patch"
      end
    end

    system "cargo", "install", *std_cargo_args(path: "cli")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/tursodb --version")

    data = %w[Bob 14 Sue 12 Tim 13]
    create = "create table students (name text, age integer);\n"
    data.each_slice(2) do |n, a|
      create << "insert into students (name, age) values ('#{n}', '#{a}');\n"
    end
    pipe_output("sqlite3 school.sqlite", create, 0)

    begin
      output_log = testpath/"output.log"
      if OS.mac?
        pid = spawn bin/"tursodb", "school.sqlite", [:out, :err] => output_log.to_s
      else
        require "pty"
        r, _w, pid = PTY.spawn bin/"tursodb", "school.sqlite", [:out, :err] => output_log.to_s
        r.winsize = [80, 43]
      end
      sleep 2
      assert_match "\".help\" for usage hints.", output_log.read
    ensure
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
