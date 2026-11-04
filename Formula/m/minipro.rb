class Minipro < Formula
  desc "Open controller for the MiniPRO TL866xx series of chip programmers"
  homepage "https://gitlab.com/DavidGriffith/minipro/"
  # GitLab tarball is keep changing checksum, so we use git tag
  url "https://gitlab.com/DavidGriffith/minipro.git",
      tag:      "0.7.4",
      revision: "3808aecb6a1dac9906a9691b93820ee1bd2b7a18"
  license "GPL-3.0-or-later"
  head "https://gitlab.com/DavidGriffith/minipro.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d6ba2a101628441d7aa16f40efe27554426cc5f6e1abc0abe98ee2d0b27447f2"
  end

  depends_on "pkgconf" => :build
  depends_on "libusb"
  depends_on "srecord"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  def install
    system "make", "CC=#{ENV.cc}", "PREFIX=#{prefix}"
    system "make", "PREFIX=#{prefix}", "MANDIR=#{share}", "install"
  end

  test do
    assert_match "minipro version #{version}", shell_output("#{bin}/minipro 2>&1", 1)

    allowed_errors = ["Device ST21C325@DIP7 not found!", "Error opening device", "No programmer found."]
    output = shell_output("#{bin}/minipro -p \"ST21C325@DIP7\" -b 2>&1", 1)
    assert_match Regexp.union(allowed_errors), output, "Error validating minipro device database."
  end
end
