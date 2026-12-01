class Lune < Formula
  desc "Standalone Luau script runtime"
  homepage "https://lune-org.github.io/docs"
  url "https://github.com/lune-org/lune/archive/refs/tags/v0.11.2.tar.gz"
  sha256 "7a09e5435d894689f1c481efe0edad6f04833302f99bfd648acef88c599d126b"
  license "MPL-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "eb29b6469ddf9dc18c9568e59c2e2469fd5d87bde8adcc5709391fcd4bcc8aaf"
  end

  depends_on "cmake" => :build
  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    if OS.ohos?
      # OHOS: aws-lc-sys's CPU jitter entropy source refuses optimized builds,
      # but cargo's size-optimized release profile forces -Oz into its CMake
      # build. Disable this optional extra entropy source on OHOS.
      ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1"
      # OHOS ships libc++ instead of libstdc++, but luau0-src defaults to
      # libstdc++ for non-Android Unix targets.
      ENV["CXXSTDLIB"] = "c++"
      # Luau's code generator uses __clear_cache, which the OHOS SDK provides
      # through its compiler builtins archive rather than libc.
      builtins = Utils.safe_popen_read("clang", "--print-libgcc-file-name").strip
      ENV.append "RUSTFLAGS", "-L #{File.dirname(builtins)} -C link-arg=-l:libclang_rt.builtins.a"
    end

    system "cargo", "install", "--all-features", *std_cargo_args(path: "crates/lune")
  end

  test do
    (testpath/"test.lua").write("print(2 + 2)")
    assert_equal "4", shell_output("#{bin}/lune run test.lua").chomp
  end
end
