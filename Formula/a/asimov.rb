class Asimov < Formula
  desc "Automatically exclude development dependencies from Time Machine backups"
  homepage "https://github.com/AsimovMac/asimov"
  url "https://github.com/AsimovMac/asimov/archive/refs/tags/v0.14.1.tar.gz"
  sha256 "de84848d2d7b0eb30c16b6230dca691de3f08303b08fa9ccf5360a131af14b5a"
  license "MIT"
  head "https://github.com/AsimovMac/asimov.git", branch: "main"

  deny_network_access!

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "155ac8587449c9de8eaa9a02b2901fe353d0c65577230bd6778e98febb968f1e"
  end

  # OpenHarmony: toybox stat does not support BSD -f syntax used in doctor.sh.
  # The launcher's umask 077 creates the cache dir without group access, which
  # blocks file creation inside on OpenHarmony (kernel policy requires group r-x
  # on the parent directory).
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
