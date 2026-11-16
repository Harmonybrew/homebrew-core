class Hub < Formula
  desc "Add GitHub support to git on the command-line"
  homepage "https://hub.github.com/"
  url "https://github.com/mislav/hub/archive/refs/tags/v2.14.2.tar.gz"
  sha256 "e19e0fdfd1c69c401e1c24dd2d4ecf3fd9044aa4bd3f8d6fd942ed1b2b2ad21a"
  license "MIT"
  head "https://github.com/mislav/hub.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "40e43dc1bbb82a4a2a5f1307c9a6602164201ac5919c64cf9ccd999174d8583d"
  end

  depends_on "go" => :build

  uses_from_macos "ruby" => :build

  on_system :linux, macos: :ventura_or_newer do
    depends_on "groff" => :build
  end

  on_linux do
    depends_on "util-linux"
  end

  deny_network_access!

  def install
    if OS.ohos?
      # col is provided by bsdmainutils, not util-linux. OHOS has no
      # bsdmainutils, so skip the optional .txt man page copies; the .1 pages
      # are still generated and installed.
      inreplace "Makefile", "install: bin/hub man-pages", "install: bin/hub $(HELP_ALL)"
    end

    system "make", "install", "prefix=#{prefix}"

    bash_completion.install "etc/hub.bash_completion.sh"
    zsh_completion.install "etc/hub.zsh_completion" => "_hub"
    fish_completion.install "etc/hub.fish_completion" => "hub.fish"
  end

  test do
    system "git", "init"
    %w[haunted house].each { |f| touch testpath/f }
    system "git", "add", "haunted", "house"
    system "git", "commit", "-a", "-m", "Initial Commit"
    assert_equal "haunted\nhouse", shell_output("#{bin}/hub ls-files").strip
  end
end
