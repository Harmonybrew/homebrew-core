class Babelfish < Formula
  desc "Translate bash scripts to fish"
  homepage "https://github.com/bouk/babelfish"
  url "https://github.com/bouk/babelfish/archive/refs/tags/v1.2.1.tar.gz"
  sha256 "967a9020e905f01b0d3150a37f35d21e8d051c634eebf479bc1503d95f81a1d9"
  license "MIT"
  head "https://github.com/bouk/babelfish.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "fd93217847ec7e6fda1da51e29aee7233b5ffa0db254c5c0a89abe40d42fa241"
  end

  depends_on "go" => :build
  depends_on "fish" => :test

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(gcflags: "all=-l -B -wb=false")
    fish_function.install "babel.fish"
  end

  def caveats
    <<~EOS
      The shell hook has been installed, you can use it by running:

        $ source #{HOMEBREW_PREFIX}/share/fish/vendor_functions.d/babel.fish
    EOS
  end

  test do
    script = 'echo ${#@}'
    translated = pipe_output(bin/"babelfish", script)
    assert_equal "0", pipe_output("fish", translated).strip
  end
end
