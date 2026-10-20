class Senpai < Formula
  desc "Modern terminal IRC client"
  homepage "https://sr.ht/~delthas/senpai/"
  url "https://git.sr.ht/~delthas/senpai/archive/v0.5.0.tar.gz"
  sha256 "1793259dca5321f1365cae9d24316d5d4cd01df648d895eaa03eacb49f433db8"
  license "MIT"
  head "https://git.sr.ht/~delthas/senpai", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e1c7f0f3da26503cb4ce35dccc16c29e0fb5d6534976ec2716f94ba551a88793"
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
