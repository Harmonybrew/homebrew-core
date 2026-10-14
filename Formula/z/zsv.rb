class Zsv < Formula
  desc "Tabular data swiss-army knife CLI"
  homepage "https://github.com/liquidaty/zsv"
  url "https://github.com/liquidaty/zsv/archive/refs/tags/v1.4.4.tar.gz"
  sha256 "99486b6901d6b576bf15afceb0bcc888ceeb3f555a6d489547eefe67eff52079"
  license "MIT"
  head "https://github.com/liquidaty/zsv.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4f7bf178c7b50d2d410bf0cb082f17f752a92954bbe470d4d808483e1d0b6e35"
  end

  depends_on "jq"
  depends_on "pcre2"

  uses_from_macos "ncurses"

  deny_network_access!

  def install
    rm(Dir["app/external/{jq,pcre}*"])

    args = %W[
      --jq-prefix=#{formula_opt_prefix("jq")}
      --pcre2-8-prefix=#{formula_opt_prefix("pcre2")}
      --ncurses-dynamic
    ]

    system "./configure", *args, *std_configure_args
    system "make", "install", "VERSION=#{version}", "PCRE2_STATIC="
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/zsv version")

    input = <<~CSV
      a,b,c
      1,2,3
    CSV
    assert_equal "1", pipe_output("#{bin}/zsv count", input).strip
  end
end
