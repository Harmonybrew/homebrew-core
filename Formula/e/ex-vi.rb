class ExVi < Formula
  desc "UTF8-friendly version of traditional vi"
  homepage "https://ex-vi.sourceforge.net/"
  url "https://downloads.sourceforge.net/project/ex-vi/ex-vi/050325/ex-050325.tar.bz2"
  sha256 "da4be7cf67e94572463b19e56850aa36dc4e39eb0d933d3688fe8574bb632409"
  license all_of: ["BSD-4-Clause", "BSD-4-Clause-UC"]

  livecheck do
    url :stable
    regex(%r{url=.*?/ex[._-]v?(\d+(?:\.\d+)*)\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6dfbed930b304754785a6510ed50a8cc270b7b647f1ec7d7b1570b9db0e708fb"
  end

  uses_from_macos "ncurses"

  conflicts_with "macvim", because: "both install `vi` and `view` binaries"
  conflicts_with "vim", "vim-classic", because: "both install `ex` and `view` binaries"

  deny_network_access!

  # ex allocates its edit buffer with sbrk(), which the OHOS libc refuses to
  # grow, so patch in an mmap-backed sbrk() to build and run ex-vi on OpenHarmony.
  if OS.ohos?
    patch do
      file "Patches/ex-vi/0001-provide-sbrk-on-ohos.patch"
    end
  end

  def install
    # Fix compile with newer Clang
    ENV.append_to_cflags "-Wno-implicit-function-declaration" if DevelopmentTools.clang_build_version >= 1403
    ENV.deparallelize
    system "make", "install", "INSTALL=/usr/bin/install",
                              "PREFIX=#{prefix}",
                              "PRESERVEDIR=/var/tmp/vi.recover",
                              "TERMLIB=ncurses"
  end

  test do
    ENV["EXINIT"] = "set directory=#{testpath}"
    (testpath/"test.txt").write "hello\n"
    assert_match "\"test.txt\" 1 line, 6 characters", pipe_output("#{bin}/ex test.txt", "q\n", 0)
  end
end
