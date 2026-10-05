class Bombadillo < Formula
  desc "Non-web browser, designed for a growing list of protocols"
  homepage "https://bombadillo.colorfield.space/"
  url "https://ftp.debian.org/debian/pool/main/b/bombadillo/bombadillo_2.4.0.orig.tar.gz"
  sha256 "d52a753e7a77c5ab486f536a7c488e61c68a8c11a5e455143d281b3d8306afa0"
  license "GPL-3.0-or-later"
  head "https://tildegit.org/sloum/bombadillo.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "17cc13a68a7f8812c70255f4b2e4f1fa698429582d47659ed8e515020f2048b3"
  end

  depends_on "go" => :build

  def install
    system "make", "install", "PREFIX=#{prefix}"
  end

  test do
    require "pty"
    require "io/console"

    output_log = testpath/"output.log"
    r, w, pid = PTY.spawn(bin/"bombadillo", "gopher://bombadillo.colorfield.space", [:out, :err] => output_log.to_s)
    r.winsize = [43, 80]
    sleep 1
    w.write "q"
    begin
      r.read
    rescue Errno::EIO
      # GNU/Linux raises EIO when read is done on closed pty
    end

    status = PTY.check(pid)
    refute_nil status
    assert status.success?
    assert_match "Bombadillo is a non-web browser", output_log.read
  end
end
