class SpicetifyCli < Formula
  desc "Command-line tool to customize Spotify client"
  homepage "https://spicetify.app/"
  url "https://github.com/spicetify/cli/archive/refs/tags/v2.46.7/v2.46.7.tar.gz"
  sha256 "b6609b1f62cd2ee6bd8a6c4512d010f9ef041a219ae615cfa1d2c0904bb74729"
  license "LGPL-2.1-only"
  head "https://github.com/spicetify/cli.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6998287dd95884f583206d4d60ce9ca007ba27a7b5b1013b53e44119210feea2"
  end

  depends_on "go" => :build
  depends_on "node" => :build
  depends_on "pnpm" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
    system "pnpm", "with", "current", "install", "--frozen-lockfile"
  end

  def install
    system "go", "build", *std_go_args(ldflags: "-X main.version=#{version}", output: libexec/"spicetify")

    system "pnpm", "--offline", "with", "current", "run", "build:wrapper"

    libexec.install [
      "css-map.json",
      "CustomApps",
      "Extensions",
      "globals.d.ts",
      "jsHelper",
      "Themes",
    ]
    bin.install_symlink libexec/"spicetify"
  end

  test do
    spotify_folder = testpath/"com.spotify.Client"
    pref_file = spotify_folder/"com.spotify.client.plist"
    mkdir_p spotify_folder
    touch pref_file

    path = testpath/".config/spicetify/config-xpui.ini"
    path.write <<~INI
      [Setting]
      spotify_path            = #{spotify_folder}
      current_theme           = SpicetifyDefault
      prefs_path              = #{pref_file}
    INI

    if OS.ohos? && Process.uid.zero?
      # OHOS test environments run Homebrew as root, but spicetify's Unix admin
      # guard refuses to run in that case. Bypass it explicitly for the test only.
      quiet_system bin/"spicetify", "--bypass-admin", "config"
      assert_match version.to_s, shell_output("#{bin}/spicetify -v")

      output = shell_output("#{bin}/spicetify --bypass-admin config current_theme")
    else
      quiet_system bin/"spicetify", "config"
      assert_match version.to_s, shell_output("#{bin}/spicetify -v")

      output = shell_output("#{bin}/spicetify config current_theme")
    end
    assert_match "SpicetifyDefault", output
  end
end
