class Samurai < Formula
  desc "Ninja-compatible build tool written in C"
  homepage "https://github.com/michaelforney/samurai"
  url "https://github.com/michaelforney/samurai/releases/download/1.3/samurai-1.3.tar.gz"
  sha256 "1bc020a9e133432df51911ac71cc34322f828934d9a2282ba2916d88c15976af"
  license "Apache-2.0"
  head "https://github.com/michaelforney/samurai.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1d56706e9629c1160340c3995da32703ea5d4c2658b206753bcfab777b8fa7b1"
  end

  # Upstream dropped this historical librt patch and now passes `LDLIBS=` on
  # macOS from `install` instead. Existing patches must not be removed, so keep
  # the patch on OHOS, where the arm64_ohos bottle was built with it applied.
  # Only link librt on Linux, upstream PR ref, https://github.com/michaelforney/samurai/pull/121
  if OS.ohos?
    patch do
      url "https://github.com/michaelforney/samurai/commit/d17ee9ae9448731e7707b4af5824453298ce69d9.patch?full_index=1"
      sha256 "16d65b7857f982085a76d9594ad8899a2b6a2743cb9b8379747cded6facc8dd3"
    end
  end

  def install
    args = ["PREFIX=#{prefix}"]
    args << "LDLIBS=" if OS.mac?
    system "make", "install", *args
  end

  test do
    (testpath/"build.ninja").write <<~NINJA
      rule cc
        command = #{ENV.cc} $in -o $out
      build hello: cc hello.c
    NINJA
    (testpath/"hello.c").write <<~C
      #include <stdio.h>
      int main() {
        puts("Hello, world!");
        return 0;
      }
    C
    system bin/"samu"
    assert_match "Hello, world!", shell_output("./hello")
  end
end
