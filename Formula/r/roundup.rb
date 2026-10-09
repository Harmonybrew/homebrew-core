class Roundup < Formula
  desc "Unit testing tool"
  homepage "https://bmizerany.github.io/roundup"
  url "https://github.com/bmizerany/roundup/archive/refs/tags/v0.0.6.tar.gz"
  sha256 "20741043ed5be7cbc54b1e9a7c7de122a0dacced77052e90e4ff08e41736f01c"
  license "MIT"
  revision 1

  head "https://github.com/bmizerany/roundup.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8523b210025ba29f22c898d366625939eae5eecc6d56b4881ac3a8b8e1d958b6"
  end

  depends_on "bash" if OS.ohos?

  def install
    system "./configure", "--prefix=#{prefix}", "--sysconfdir=#{etc}"
    if OS.ohos?
      # Use the brewed bash: the Makefile bakes $(SHELL) into the script's
      # shebang, and OpenHarmony has no /bin/bash
      system "make", "SHELL=#{formula_opt_bin("bash")}/bash"
    else
      system "make", "SHELL=/bin/bash"
    end
    system "make", "install"
  end

  test do
    system bin/"roundup", "-v"
  end
end
