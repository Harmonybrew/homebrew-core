class Neatvi < Formula
  desc "Clone of ex/vi for editing bidirectional utf-8 text"
  homepage "https://repo.or.cz/neatvi.git"
  url "https://repo.or.cz/neatvi.git",
      tag:      "20",
      revision: "99f326adb10b40e53475beecec12e4a4eae92973"
  license "ISC"
  head "https://repo.or.cz/neatvi.git", branch: "master"

  def install
    system "make"
    bin.install "vi" => "neatvi"
  end

  test do
    pipe_output(bin/"neatvi", ":q\n")
  end
end
