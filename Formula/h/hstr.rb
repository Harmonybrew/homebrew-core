class Hstr < Formula
  desc "Bash and zsh history suggest box"
  homepage "https://github.com/dvorka-oss/hstr"
  url "https://github.com/dvorka/hstr/archive/refs/tags/v3.2.tar.gz"
  sha256 "bceab1cb3c3b636d9ff4dfbaf8b035530e76a36d948767ed1735c4e79d7473eb"
  license "Apache-2.0"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ffcaba066130f25a38c0b9b71a20d7057e73b52686ecf974e65ab7fed6a36a9b"
  end

  # OHOS builds from the GitHub source archive, which does not ship a generated
  # `configure`; upstream's release tarball does, so upstream no longer needs
  # autotools. Keep them for OHOS so `autoreconf` can run in `install`.
  if OS.ohos?
    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build
  end
  depends_on "pkgconf" => :build
  depends_on "readline"

  uses_from_macos "ncurses"

  def install
    # OHOS builds from the source archive and must generate `configure`;
    # upstream's release tarball already ships the generated file.
    system "autoreconf", "--force", "--install", "--verbose" if OS.ohos?
    system "./configure", *std_configure_args
    system "make", "install"
  end

  test do
    require "pty"
    require "io/console"

    ENV["HISTFILE"] = testpath/".hh_test"
    (testpath/".hh_test").write("test\n")

    output = ""
    PTY.spawn(bin/"hh", "-n") do |r, _w, _pid|
      r.winsize = [24, 80]
      begin
        r.each_line { |line| output += line }
      rescue Errno::EIO
        # GNU/Linux raises EIO when read is done on closed pty
      end
    end
    assert_match "test", output
  end
end
