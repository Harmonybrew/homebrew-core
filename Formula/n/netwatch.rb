class Netwatch < Formula
  desc "Cross-platform realtime network diagnostics TUI"
  homepage "https://www.netwatchlabs.com/labs/netwatch"
  url "https://github.com/matthart1983/netwatch/archive/refs/tags/v1.0.1.tar.gz"
  sha256 "205abf4b4ad62b046a535dfbfe03a8601ef03fc1230ccfd81651bd3b3d9e5464"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a637b606c9304a934df22cece5caeacc2cc2406429033ae5f15998d4a42e101f"
  end

  depends_on "rust" => :build

  uses_from_macos "libpcap"

  if OS.ohos?
    # errno 0.2.8 (pulled in by pcap) assumes glibc's __xpg_strerror_r for
    # every target_os="linux"; OHOS reports target_os="linux" but uses musl
    # libc, so vendor a copy patched to use the POSIX strerror_r instead.
    resource "errno" do
      url "https://static.crates.io/crates/errno/errno-0.2.8.crate"
      sha256 "f639046355ee4f37944e44f60642c6f3a7efa3cf6b78c78a0d989a8ce6c396a1"

      patch do
        file "Patches/netwatch/0001-ohos-errno-strerror-r.patch"
      end
    end

    # Mount the patched errno crate as a path dependency.
    patch do
      file "Patches/netwatch/0002-ohos-vendor-errno.patch"
    end
  end

  deny_network_access!

  def fetch
    if OS.ohos?
      resource("errno").stage do
        (buildpath/"vendor/errno").install Dir["*"]
      end
      system "cargo", "update", "--package", "errno@0.2.8", "--precise", "0.2.8"
    end

    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    Open3.popen2("script", "-q", "screenlog.ansi") do |input, _, wait_thr|
      input.puts "stty rows 80 cols 130"
      input.puts "env LC_CTYPE=en_US.UTF-8 LANG=en_US.UTF-8 TERM=xterm #{bin}/netwatch"
      sleep 1
      # bring up help dialog
      input.puts "?"
      sleep 1
      input.close
    ensure
      Process.kill("TERM", wait_thr.pid)
    end

    screenlog = (testpath/"screenlog.ansi").binread
    assert_match "topo", screenlog
    # match text in help dialog
    assert_match "Toggle this help overlay", screenlog
  end
end
