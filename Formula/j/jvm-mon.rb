class JvmMon < Formula
  desc "Console-based JVM monitoring"
  homepage "https://ajermakovics.github.io/jvm-mon/"
  url "https://github.com/ajermakovics/jvm-mon/archive/refs/tags/1.4.tar.gz"
  sha256 "1fda84dbb8e848c1fe6046468a290ac53fcfeb147db8585d9f4ea2ecbdec0058"
  license "Apache-2.0"
  head "https://github.com/ajermakovics/jvm-mon.git", branch: "main"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "25f0470846d964a3375036b1487a561471950a1b2d7bb37440f2e458ce4ec05e"
  end

  depends_on "go" => :build
  depends_on "openjdk" => :build

  allow_network_access! :test

  def fetch
    system "go", "mod", "download", "-C", "jvm-mon-go"
  end

  def install
    cd "jvm-mon-go" do
      system "./make-agent.sh"
      system "go", "build", *std_go_args(ldflags: "-X main.version=#{version}")
    end
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/jvm-mon -v 2>&1")

    require "pty"
    ENV["TERM"] = "xterm"
    PTY.spawn(bin/"jvm-mon") do |_r, w, _pid|
      sleep 1
      w.write "q"
    end
  end
end
