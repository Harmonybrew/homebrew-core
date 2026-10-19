class Ad < Formula
  desc "Adaptable text editor inspired by vi, kakoune, and acme"
  homepage "https://github.com/sminez/ad"
  url "https://github.com/sminez/ad/archive/refs/tags/0.4.0.tar.gz"
  sha256 "e35cf1030bc24bf336066fcd367e8a022d097357b896cb316183993951d4ffb8"
  license "MIT"
  revision 1
  head "https://github.com/sminez/ad.git", branch: "develop"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f4ab36d10b9a5fa0f5d850de427a539b142ec442bdfa60ef89d89b8a03da2a53"
  end

  depends_on "rust" => :build

  deny_network_access!

  # OpenHarmony: Unix domain sockets are not supported and /tmp is read-only,
  # causing the 9p server thread to panic on bind. Also guard against panicking
  # when stdout is not a terminal (e.g. headless/CI environments).
  if OS.ohos?
    patch do
      file "Patches/ad/0001-graceful-exit-no-tty.patch"
    end
  end

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
    man.install buildpath/"docs/man/ad.1"
  end

  test do
    # ad is a gui application
    assert_match "ad v#{version}", shell_output("#{bin}/ad --version").strip

    # test scripts
    (testpath/"test.txt").write <<~TXT
      Hello, World!
      Goodbye, World!
      hello, John!
      Hi, Alex!
    TXT

    (testpath/"hello.ad").write <<~AD
      ,
      x/[Hh]ello, (.*)!/
      p/{1}\\n/
    AD

    assert_match "World\nJohn\n", shell_output("#{bin}/ad -f #{testpath}/hello.ad #{testpath}/test.txt")
  end
end
