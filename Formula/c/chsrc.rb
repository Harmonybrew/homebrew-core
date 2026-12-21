class Chsrc < Formula
  desc "Change Source for every software on every platform from the command-line"
  homepage "https://chsrc.run/"
  url "https://github.com/RubyMetric/chsrc/archive/refs/tags/v0.2.8.tar.gz"
  sha256 "cfb5b0d8bbe1699b72f46780b412eed138884309bfbc21811234f6bce7225d62"
  license "GPL-3.0-or-later"
  head "https://github.com/RubyMetric/chsrc.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "36bfae8fcf3dc8c9090a0246b061608429aca2eaf4cc9aadbcd9c588b434fb9e"
  end

  if OS.ohos?
    # Add HarmonyOS/OpenHarmony OS detection to XY library.
    # XY library's _xy_detect_os doesn't recognize HarmonyOS, causing SIGABRT.
    patch do
      file "Patches/chsrc/0001-add-ohos-os-detection.patch"
    end
  end

  def install
    system "make"
    bin.install "chsrc"
  end

  test do
    assert_match(/mirrorz\s*MirrorZ.*MirrorZ/, shell_output("#{bin}/chsrc list"))
    assert_match version.to_s, shell_output("#{bin}/chsrc --version")
  end
end
