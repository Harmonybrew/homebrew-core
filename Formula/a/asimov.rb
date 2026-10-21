class Asimov < Formula
  desc "Automatically exclude development dependencies from Time Machine backups"
  homepage "https://github.com/AsimovMac/asimov"
  url "https://github.com/AsimovMac/asimov/archive/refs/tags/v0.12.0.tar.gz"
  sha256 "1bd90fbf33d5e72bf578be3959c3a9e3cfb36951e364572d5f9f607889da86db"
  license "MIT"
  revision 1
  head "https://github.com/AsimovMac/asimov.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6d0b7c1f9fe03b1673ef53cf54e84642f7c9e57bd40ec7fa4fd5d5780e24b194"
  end

  # OpenHarmony: toybox find duplicates paths with long -or chains, and toybox
  # stat does not support BSD -f syntax used in doctor.sh. The launcher's
  # umask 077 creates the cache dir without group access, which blocks file
  # creation inside on OpenHarmony (kernel policy requires group r-x on the
  # parent directory).
  if OS.ohos?
    patch do
      file "Patches/asimov/0001-fix-toybox-compat.patch"
    end

    patch do
      file "Patches/asimov/0002-ohos-relax-umask-for-cache-dir.patch"
    end
  end

  def install
    bin.install "bin/asimov"
    libexec.install "lib/asimov"
    pkgshare.install Dir["data/*"]
  end

  # Asimov will run in the background on a daily basis
  service do
    run opt_bin/"asimov"
    run_type :interval
    interval 86400 # 24 hours = 60 * 60 * 24
  end

  test do
    assert_match "No new directories to exclude", shell_output(bin/"asimov")
  end
end
