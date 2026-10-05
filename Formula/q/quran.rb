class Quran < Formula
  desc "Print Qur'an chapters and verses right in the terminal"
  homepage "https://git.hanabi.in/quran-go"
  url "https://git.hanabi.in/repos/quran-go.git",
      tag:      "v1.0.1",
      revision: "c0e271a69a2e817bf75c8ad79a1fc93aa1b868c9"
  license "AGPL-3.0-only"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "24ad173c50bc68a6caf21e3c80e79a724f7caab67f94b2b2784642a9770d2049"
  end

  depends_on "go" => :build

  allow_network_access! :test

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args, "src/main.go"
  end

  test do
    assert_match "Saheeh International", shell_output("#{bin}/quran ls-translations")

    op = shell_output("#{bin}/quran -trans 20 1:1").strip
    assert_equal "In the name of Allāh, the Entirely Merciful, the Especially Merciful.", op
  end
end
