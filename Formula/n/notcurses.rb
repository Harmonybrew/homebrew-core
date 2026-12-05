class Notcurses < Formula
  desc "Blingful character graphics/TUI library"
  homepage "https://nick-black.com/dankwiki/index.php/Notcurses"
  url "https://github.com/dankamongmen/notcurses/archive/refs/tags/v3.0.18.tar.gz"
  sha256 "229c6ee7448019c1a4b277df2c47ec0bf3a2ea18bde4f91d96232fc9387a4ea1"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6e807c16bcf68239ed264dfa58e3ac1afd47cbebe433a540d7751a180da75557"
  end

  depends_on "cmake" => :build
  depends_on "doctest" => :build
  depends_on "pandoc" => :build
  depends_on "pkgconf" => :build
  depends_on "ffmpeg"
  depends_on "libdeflate"
  depends_on "libunistring"
  depends_on "ncurses"

  deny_network_access!

  if OS.ohos?
    # OHOS' musl does not export pthread_cancel, so supply the same ENOSYS
    # stub that its static libc archive provides.
    patch do
      file "Patches/notcurses/0001-ohos-pthread-cancel.patch"
    end
  end

  def install
    if OS.ohos?
      # OHOS' musl ships libm/librt as empty archives that CMake's
      # find_library cannot see; name them directly for the linker.
      system "cmake", "-S", ".", "-B", "build", "-DCMAKE_INSTALL_RPATH=#{rpath}",
             "-DLIBM=m", "-DLIBRT=rt", *std_cmake_args
    else
      system "cmake", "-S", ".", "-B", "build", "-DCMAKE_INSTALL_RPATH=#{rpath}", *std_cmake_args
    end
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    require "pty"

    # Notcurses rejects dumb terminals; it opens `/dev/tty`, so give it its own PTY to avoid SIGTTOU
    ENV["TERM"] = "dumb"
    output_log = testpath/"output.log"
    PTY.spawn(bin/"notcurses-info", [:out, :err] => output_log.to_s) do |r, _w, pid|
      r.read
    rescue Errno::EIO
      # GNU/Linux raises EIO when read is done on closed pty
    ensure
      Process.wait(pid)
    end
    assert_equal 1, $CHILD_STATUS.exitstatus
    assert_match "required terminfo capability 'cup' not defined", output_log.read
  end
end
