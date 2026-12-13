class Jqp < Formula
  desc "TUI playground to experiment and play with jq"
  homepage "https://github.com/noahgorstein/jqp"
  url "https://github.com/noahgorstein/jqp/archive/refs/tags/v0.9.0.tar.gz"
  sha256 "9867603fa20773b6bc701b15cfd1b1ea984c741151825eb83e8d6778fde6d18a"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4ecd97080be9208c69d9fdb707487468e9cd66d6d1f81df2c2d2a3934caa7b1c"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args
    generate_completions_from_executable(bin/"jqp", shell_parameter_format: :cobra)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/jqp --version")
    assert_match "Error: please provide an input file", if OS.mac?
      shell_output("#{bin}/jqp 2>&1", 1)
    else
      require "pty"
      r, _w, pid = PTY.spawn("#{bin}/jqp 2>&1")
      Process.wait(pid)
      r.read_nonblock(1024)
    end
  end
end
