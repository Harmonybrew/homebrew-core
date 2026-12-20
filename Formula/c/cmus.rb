class Cmus < Formula
  desc "Music player with an ncurses based interface"
  homepage "https://cmus.github.io/"
  url "https://github.com/cmus/cmus/archive/refs/tags/v2.13.1.tar.gz"
  sha256 "b328827cfbb683e645d236d58d633127a2ed3eb703377151b18ad8a66b1f6837"
  license "GPL-2.0-or-later"
  head "https://github.com/cmus/cmus.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "633d82d30e435308d28d02b89982a5bdb262b25009b6ff816fa52ed620501f6a"
  end

  depends_on "pkgconf" => :build
  depends_on "faad2"
  depends_on "ffmpeg"
  depends_on "flac"
  depends_on "libao" # See https://github.com/cmus/cmus/issues/1130
  depends_on "libvorbis"
  depends_on "mad"
  depends_on "ncurses"
  depends_on "opusfile"

  on_linux do
    depends_on "alsa-lib"
    depends_on "pulseaudio"
  end

  deny_network_access!

  def install
    # OpenHarmony's linker uses namespaced symbol resolution: dlopen'ed plugins
    # need DF_1_GLOBAL to resolve symbols from the main executable.
    ENV.append "LDFLAGS", "-Wl,-z,global" if OS.ohos?

    # https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=765634#10
    # https://www.gnu.org/licenses/license-list.html#MPL
    # https://www.mozilla.org/en-US/MPL/1.1/FAQ/
    odie "mp4v2 is licensed under MPL-1.1 which is incompatible with GPL!" if deps.map(&:name).include?("mp4v2")

    args = [
      "prefix=#{prefix}",
      "mandir=#{man}",
      "CONFIG_WAVPACK=n",
      "CONFIG_MPC=n",
      "CONFIG_AO=y",
    ]
    system "./configure", *args
    system "make", "install"
  end

  test do
    plugins = shell_output("#{bin}/cmus --plugins")
    expected_plugins = %w[
      aac
      cue
      ffmpeg
      flac
      mad
      mp4
      opus
      vorbis
      wav
      ao
    ]
    expected_plugins += OS.mac? ? %w[coreaudio] : %w[alsa pulse]

    expected_plugins.each do |plugin|
      assert_match plugin, plugins, "#{plugin} plugin not found!"
    end
  end
end
