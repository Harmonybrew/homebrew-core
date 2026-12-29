class Dnglab < Formula
  desc "Camera RAW to DNG file format converter"
  homepage "https://github.com/dnglab/dnglab"
  url "https://github.com/dnglab/dnglab/archive/refs/tags/v0.9.0.tar.gz"
  sha256 "b538d1d31448f06560923fbd42e661aa13d9b607885f24c5819cf8198bc84c21"
  license "LGPL-2.1-only"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ddf48683a9202efb316fbf3b5ab9c671d9daacea368abe7f4ddd89c6898f826b"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args(path: "bin/dnglab")

    generate_completions_from_executable(bin/"dnglab", "completions")

    system "cargo", "run", "--jobs", ENV.make_jobs.to_s, "--locked", "--release",
           "--package", "dnglab-mangen", "--", "manpages"
    man1.install Dir["manpages/*.1"]
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/dnglab --version")

    touch testpath/"not_a_dng.dng"
    output = shell_output("#{bin}/dnglab analyze --raw-checksum not_a_dng.dng 2>&1", 7)
    assert_match "Error: No decoder found, model '', make: '', mode: ''", output
  end
end
