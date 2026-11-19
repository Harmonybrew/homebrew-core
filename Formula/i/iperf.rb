class Iperf < Formula
  desc "Tool to measure maximum TCP and UDP bandwidth"
  homepage "https://sourceforge.net/projects/iperf2/"
  url "https://downloads.sourceforge.net/project/iperf2/iperf-2.2.2.tar.gz"
  sha256 "4008e1dc7cdeb68605747e11e954a5b25f4646ab6d71207d979acec5de7d385a"
  license "BSD-3-Clause"

  livecheck do
    url :stable
    regex(%r{url=.*?/iperf[._-]v?(\d+(?:\.\d+)+)\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c9ebfba913d6697a60fa06d53a1a68acf2e83205812d56fe77bc4d47dd582d21"
  end

  if OS.ohos?
    # OHOS libc names the UDP checksum field uh_sum instead of check.
    patch do
      file "Patches/iperf/0001-ohos-udp-checksum-field.patch"
    end
  end

  allow_network_access! :test

  def install
    system "./configure", "--disable-dependency-tracking", "--prefix=#{prefix}"
    system "make", "install"
  end

  test do
    server = IO.popen("#{bin}/iperf --server")
    sleep 1
    assert_match "Bandwidth", pipe_output("#{bin}/iperf --client 127.0.0.1 --time 1")
  ensure
    Process.kill("SIGINT", server.pid)
    Process.wait(server.pid)
  end
end
