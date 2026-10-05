class ThePlatinumSearcher < Formula
  desc "Multi-platform code-search similar to ack and ag"
  homepage "https://github.com/monochromegane/the_platinum_searcher"
  url "https://github.com/monochromegane/the_platinum_searcher/archive/refs/tags/v2.2.0.tar.gz"
  sha256 "3d5412208644b13723b2b7ca4af0870d25c654e3a76feee846164c51b88240b0"
  license "MIT"
  head "https://github.com/monochromegane/the_platinum_searcher.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5b73e523c3122e2e5c10c3d77653bbd8dd7e9ea7e2d92f9fb55b7461ed446e4e"
  end

  depends_on "go" => :build

  conflicts_with "tcl-tk", because: "both install `pt` binaries"

  # Patch to remove godep dependency. Remove when this is merged into a release.
  patch do
    url "https://github.com/monochromegane/the_platinum_searcher/commit/763f368fe26fa44a12e1a37598185322aa30ba8f.patch?full_index=1"
    sha256 "2ee0f53065663f22f3c44b30c5804e37b8cb49200a30c4513b9ef668441dd543"
    type :unofficial
    resolves "https://github.com/monochromegane/the_platinum_searcher/pull/211"
  end

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(output: bin/"pt"), "./cmd/pt"
  end

  test do
    path = testpath/"hello_world.txt"
    path.write "Hello World!"

    lines = shell_output("#{bin}/pt 'Hello World!' #{path}").strip.split(":")
    assert_equal "Hello World!", lines[2]
  end
end
