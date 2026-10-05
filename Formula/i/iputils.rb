class Iputils < Formula
  desc "Set of small useful utilities for Linux networking"
  homepage "https://github.com/iputils/iputils"
  url "https://github.com/iputils/iputils/archive/refs/tags/20250605.tar.gz"
  sha256 "19e680c9eef8c079da4da37040b5f5453763205b4edfb1e2c114de77908927e4"
  license all_of: ["GPL-2.0-or-later", "BSD-3-Clause"]
  head "https://github.com/iputils/iputils.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "81ce4a05ca4c28dec7c0e4c8d8a19c22c51d7df7df8339e0a40647a9043075b1"
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "libxslt"
  depends_on :linux

  def install
    # OHOS's musl-based libc doesn't provide glibc's program_invocation_short_name,
    # which iputils_common.c's fallback error() and clockdiff.c reference.
    if OS.ohos?
      inreplace "iputils_common.c", "program_invocation_short_name", '"iputils"'
      inreplace "clockdiff.c", "program_invocation_short_name", '"iputils"'
    end

    args = %w[
      -DBUILD_MANS=true
      -DUSE_CAP=false
      -DSKIP_TESTS=true
    ]

    system "meson", "setup", "build", *args, *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/ping -V")
  end
end
