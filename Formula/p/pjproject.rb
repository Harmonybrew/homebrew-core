class Pjproject < Formula
  desc "C library for multimedia protocols such as SIP, SDP, RTP and more"
  homepage "https://www.pjsip.org/"
  license "GPL-2.0-or-later"
  head "https://github.com/pjsip/pjproject.git", branch: "master"

  stable do
    url "https://github.com/pjsip/pjproject/archive/refs/tags/2.18.tar.gz"
    sha256 "3b5e875d6023e608b3230901cc50b08582d8483a647d0c11578ac29f39101634"
  end

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e0061c674b18cfe2e3ea5733583f80b0caad9ff50baf76e5e7baa35832a477c0"
  end

  depends_on "openssl@4"

  def install
    system "./configure", *std_configure_args
    ENV.deparallelize
    system "make", "dep"
    system "make"
    system "make", "install"

    arch = Hardware::CPU.arm? ? "aarch64" : Hardware::CPU.arch.to_s
    target = if OS.mac?
      "apple-darwin#{OS.kernel_version}"
    elsif OS.ohos?
      # OHOS userland is musl-based, so pjproject names its target with a
      # "-linux-musl" triple instead of the glibc "-linux-gnu" one.
      "unknown-linux-musl"
    elsif Hardware::CPU.arm?
      "unknown-linux-gnu"
    else
      "pc-linux-gnu"
    end

    bin.install "pjsip-apps/bin/pjsua-#{arch}-#{target}" => "pjsua"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/pjsua --version 2>&1")
  end
end
