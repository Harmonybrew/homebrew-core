class Timidity < Formula
  desc "Software synthesizer"
  homepage "https://timidity.sourceforge.net/"
  url "https://downloads.sourceforge.net/project/timidity/TiMidity++/TiMidity++-2.15.0/TiMidity++-2.15.0.tar.bz2"
  sha256 "161fc0395af16b51f7117ad007c3e434c825a308fa29ad44b626ee8f9bb1c8f5"
  license "GPL-2.0-or-later"

  livecheck do
    url :stable
    regex(%r{url=.*?/TiMidity%2B%2B[._-]v?(\d+(?:\.\d+)+)\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0e9ab55cf27218c56aa375f697d0b5415bbd9c4b1f4fa6a93b717d4293fe2d56"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build

  depends_on "flac"
  depends_on "libao"
  depends_on "libogg"
  depends_on "libvorbis"
  depends_on "speex"

  resource "freepats" do
    url "https://github.com/feross/freepats/archive/refs/tags/v1.0.3.tar.gz"
    sha256 "d79fa8719500880627b1b65286fde6ddb06274540a3eba21178d2058d525007e"
  end

  def install
    ENV.append_to_cflags "-DSTDC_HEADERS" if OS.mac?
    # autoconf 2.73 selects C23, which rejects the K&R declarations in this codebase
    ENV["ac_cv_prog_cc_c23"] = "no"
    audio_options = %w[
      vorbis
      flac
      speex
      ao
    ]
    audio_options << "darwin" if OS.mac?

    system "./autogen.sh" if Hardware::CPU.arm?
    system "./configure", "--disable-dependency-tracking",
                          "--prefix=#{prefix}",
                          "--mandir=#{man}",
                          "--enable-audio=#{audio_options.join(",")}"
    system "make", "install"

    # Freepats instrument patches from https://github.com/feross/freepats
    (share/"freepats").install resource("freepats")
    pkgshare.install_symlink share/"freepats/Tone_000",
                             share/"freepats/Drum_000",
                             share/"freepats/freepats.cfg" => "timidity.cfg"
  end

  test do
    system bin/"timidity"
  end
end
