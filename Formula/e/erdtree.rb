class Erdtree < Formula
  desc "Multi-threaded file-tree visualizer and disk usage analyzer"
  homepage "https://github.com/solidiquis/erdtree"
  url "https://github.com/solidiquis/erdtree/archive/refs/tags/v3.1.2.tar.gz"
  sha256 "1758e7ad8f7be59bc3c6bda8b058097509f9db6f40ad57c4b0b361e3be439297"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "922d2d5b6a3497205951de4a5d71e6339895990dc12222fb49665855f9bb3517"
  end

  depends_on "rust" => :build

  deny_network_access!

  if OS.ohos?
    # OHOS uses target_env "ohos", which nix 0.26 (pulled in by ctrlc 3.4)
    # does not recognize. Use the newer ctrlc/nix releases with OHOS support.
    patch do
      file "Patches/erdtree/0001-ohos-use-nix-with-ohos-support.patch"
    end
  end

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
    generate_completions_from_executable(bin/"erd", shell_parameter_format: "--completions=")
  end

  test do
    touch "test.txt"
    assert_match "test.txt", shell_output("#{bin}/erd")
  end
end
