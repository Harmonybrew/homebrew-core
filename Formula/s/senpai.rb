class Senpai < Formula
  desc "Modern terminal IRC client"
  homepage "https://sr.ht/~delthas/senpai/"
  url "https://git.sr.ht/~delthas/senpai/archive/v0.5.0.tar.gz"
  sha256 "1793259dca5321f1365cae9d24316d5d4cd01df648d895eaa03eacb49f433db8"
  license "MIT"
  head "https://git.sr.ht/~delthas/senpai", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ae02fdbca59d3afc08fc96c0e7bc403453c1425199736f2a30e49eb78dbc630f"
  end

  depends_on "go" => :build
  depends_on "scdoc" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "make"
    system "make", "install", "PREFIX=#{prefix}"
  end

  test do
    require "pty"

    stdout, _stdin, _pid = PTY.spawn bin/"senpai"
    _ = stdout.readline
    assert_equal "Configuration assistant: senpai will create a configuration file for you.\r\n", stdout.readline
  end
end
