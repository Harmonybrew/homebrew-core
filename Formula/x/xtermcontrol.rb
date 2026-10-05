class Xtermcontrol < Formula
  desc "Control xterm properties such as colors, title, font and geometry"
  homepage "https://thrysoee.dk/xtermcontrol/"
  url "https://thrysoee.dk/xtermcontrol/xtermcontrol-3.11.tar.gz"
  sha256 "49ea6d3eda0dbcf875363763cefe1818ce6786b9910255ea641d9786bdafd44c"
  license "GPL-2.0-or-later"

  livecheck do
    url :homepage
    regex(/href=.*?xtermcontrol[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c34cf9a5274cf9a996c81dde7323ca8b6514906d550220cf7f1fb78a4316af38"
  end

  def install
    system "./configure", *std_configure_args
    system "make", "install"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/xtermcontrol --version")

    # Harmonybrew: on OHOS xtermcontrol cannot get the controlling terminal and
    # reports a different error than macOS; upstream only covers the macOS case.
    expected = if OS.ohos?
      "failed to get controlling terminal"
    else
      "--get-fg is unsupported or disallowed by this terminal"
    end
    assert_match expected, shell_output("#{bin}/xtermcontrol --force --get-fg 2>&1", 1)
  end
end
