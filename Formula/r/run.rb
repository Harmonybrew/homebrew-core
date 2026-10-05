class Run < Formula
  desc "Easily manage and invoke small scripts and wrappers"
  homepage "https://github.com/TekWizely/run"
  url "https://github.com/TekWizely/run/archive/refs/tags/v0.11.2.tar.gz"
  sha256 "942427701caa99a9a3a6458a121b5c80b424752ea8701b26083841de5ae43ff6"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "11494d8467008c56e8460cb0c6ae872e803a3a185ee3d755236e91c59eeaa7e7"
  end

  depends_on "go" => :build

  conflicts_with "run-kit", because: "both install a `run` binary"

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args
  end

  test do
    text = "Hello Homebrew!"
    task = "hello"
    (testpath/"Runfile").write <<~MAKE
      #{task}:
        echo #{text}
    MAKE
    assert_equal text, shell_output("#{bin}/#{name} #{task}").chomp
  end
end
