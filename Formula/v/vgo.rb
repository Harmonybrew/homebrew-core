class Vgo < Formula
  desc "Project scaffolder for Go, written in Go"
  homepage "https://github.com/vg006/vgo"
  url "https://github.com/vg006/vgo/archive/refs/tags/v0.3.0.tar.gz"
  sha256 "262ab18eb8e2f68031e17727c1c8b0e01e61c385dcd7addbd2c1ae86ecd312b4"
  license "MIT"
  head "https://github.com/vg006/vgo.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7b41d987b7d92e83cf3ef1ff29e0142c19168a2f21a117292d2a3dffa62fd198"
  end

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args

    generate_completions_from_executable(bin/"vgo", shell_parameter_format: :cobra)
  end

  test do
    # Harmonybrew: on OHOS `vgo build` succeeds and prints build/install status,
    # while upstream expects it to fail.
    expected = if OS.ohos?
      "┃ ✔ Built vgo\n┃ ✔ Installed vgo"
    else
      "Failed to build the vgo tool"
    end
    assert_match expected, shell_output("#{bin}/vgo build 2>&1")
  end
end
