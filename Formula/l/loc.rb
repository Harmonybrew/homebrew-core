class Loc < Formula
  desc "Count lines of code quickly"
  homepage "https://github.com/cgag/loc"
  url "https://github.com/cgag/loc/archive/refs/tags/v0.5.0.tar.gz"
  sha256 "6f8cc9d430087275ad2a4debaeab72e93b3ffaf3a4b451b819d12be09666c3a6"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8dc21107cd3e3beacd0661d083ff454a971929fbd4cb4c9cec3ddfd11460f30b"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    if OS.ohos?
      # The locked libc predates OpenHarmony target support and fails to compile.
      system "cargo", "update", "--package", "libc", "--precise", "0.2.191"
    end
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    (testpath/"test.cpp").write <<~CPP
      #include <stdio.h>
      int main() {
        println("Hello World");
        return 0;
      }
    CPP
    system bin/"loc", "test.cpp"
  end
end
