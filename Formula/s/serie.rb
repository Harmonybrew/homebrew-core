class Serie < Formula
  desc "Rich git commit graph in your terminal"
  homepage "https://lusingander.github.io/serie/"
  url "https://github.com/lusingander/serie/archive/refs/tags/v0.11.2.tar.gz"
  sha256 "fe5362c519ce53749053790e049e3776a999bd3407433648483e38db22359b93"
  license "MIT"
  head "https://github.com/lusingander/serie.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a13aa7edcb9de73ae5a460f8585a3b5c406920603361c19996aeaab8d34f02bd"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/serie --version")

    system "git", "init"
    system "git", "commit", "--allow-empty", "-m", "Initial commit"

    begin
      output_log = testpath/"output.log"
      if OS.mac?
        pid = spawn bin/"serie", [:out, :err] => output_log.to_s
      else
        require "pty"
        if OS.ohos?
          # The OHOS shell does not forward SIGTERM to its child, so exec serie directly.
          r, _w, pid = PTY.spawn("exec #{bin}/serie > #{output_log}")
        else
          r, _w, pid = PTY.spawn("#{bin}/serie > #{output_log}")
        end
        r.winsize = [80, 130]
      end
      sleep 1
      assert_match "Initial commit", output_log.read
    ensure
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
