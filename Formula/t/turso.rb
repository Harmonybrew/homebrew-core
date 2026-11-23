class Turso < Formula
  desc "Interactive SQL shell for Turso"
  homepage "https://github.com/tursodatabase/turso"
  url "https://github.com/tursodatabase/turso/archive/refs/tags/v0.8.4.tar.gz"
  sha256 "c678c98a1f7a7ed1cf609bfbc5655198de4c6e19d62a941875d4d161584aecde"
  license "MIT"
  head "https://github.com/tursodatabase/turso.git", branch: "main"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ccffee633d0694ab104329613c0290aea515cfc50dff4dc8d150b278a8196030"
  end

  depends_on "rust" => :build
  # muslext supplies qsort_r(3), which musl libc does not export.
  depends_on "muslext" if OS.ohos?
  uses_from_macos "sqlite" => :test

  if OS.ohos?
    # simsimd's AArch64 SIMD code does not build with the OHOS clang
    # toolchain; the feature is optional and Turso has scalar fallbacks.
    patch do
      file "Patches/turso/0001-ohos-disable-simd.patch"
    end

    # nix 0.29.0 predates target_env="ohos" and selects the wrong ioctl
    # request type, which breaks rustyline's ioctl_read_bad! macro. Mount the
    # patched crate via [patch.crates-io] so the offline build uses it.
    resource "nix" do
      url "https://static.crates.io/crates/nix/nix-0.29.0.crate"
      sha256 "71e2746dc3a24dd78b3cfcb7be93368c6de9963d30f43a6a73998a9cf4b17b46"
    end
    resource "zstd-sys" do
      url "https://static.crates.io/crates/zstd-sys/zstd-sys-2.0.16+zstd.1.5.7.crate"
      sha256 "91e19ebc2adc8f83e43039e79776e3fda8ca919132d68a1fed6a5faca2683748"
      patch do
        file "Patches/turso/0003-ohos-zstd-qsort-r.patch"
      end
    end
  end

  deny_network_access!

  def fetch
    if OS.ohos?
      # Stage nix as a path source in buildpath, then re-resolve it while
      # network access is still allowed, so the offline build picks up the
      # patched crate instead of the copy in the cargo cache.
      resource("nix").stage { (buildpath/"vendor/nix").install Dir["*"] }
      resource("zstd-sys").stage { (buildpath/"vendor/zstd-sys").install Dir["*"] }
      File.write(buildpath/"Cargo.toml", <<~EOS, mode: "a")
        [patch.crates-io]
        nix = { path = "vendor/nix" }
        zstd-sys = { path = "vendor/zstd-sys" }
      EOS
      system "patch", "-p1", "-d", "vendor/nix",
             "-i", tap.path/"Patches/turso/0002-ohos-nix-ioctl.patch"
      system "cargo", "update", "--package", "nix@0.29.0", "--precise", "0.29.0"
      system "cargo", "update", "--package", "zstd-sys@2.0.16+zstd.1.5.7",
             "--precise", "2.0.16+zstd.1.5.7"
    end

    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # Rust 1.100 resolves std `Vec::new_in` first: https://github.com/tursodatabase/turso/issues/9463
    inreplace "core/index_method/fts/directory.rs", "DynVec::new_in(",
              "<DynVec<u8> as TursoVecInExt<u8, DynAllocator>>::new_in("

    if OS.ohos?
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      ENV.append "LIBS", "-lmuslext"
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
