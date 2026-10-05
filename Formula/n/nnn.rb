class Nnn < Formula
  desc "Tiny, lightning fast, feature-packed file manager"
  homepage "https://github.com/jarun/nnn"
  url "https://github.com/jarun/nnn/archive/refs/tags/v5.3.tar.gz"
  sha256 "79ee69f3ced7c0778d207df76b4d4d680636975ccda002eeb19d0917fcba3d36"
  license "BSD-2-Clause"
  head "https://github.com/jarun/nnn.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "fe405fd2aa05ff301df6345c7a1c910e65fe0017f82454401bd07ed83dfcea88"
  end

  depends_on "gnu-sed"
  depends_on "ncurses"
  depends_on "readline"

  def install
    if OS.ohos?
      # HarmonyOS is musl-based: musl provides no <fts.h> (nnn includes it but walks
      # with readdir and never calls FTS), and the thread-pinning block is guarded by
      # __linux__ (which OHOS also defines) yet uses glibc-only affinity APIs. Adapt
      # src/nnn.c for the OHOS toolchain before building.
      inreplace "src/nnn.c", "#include <fts.h>\n", ""
      inreplace "src/nnn.c",
                "#ifdef __linux__\n#ifndef __TERMUX__\n\t/* Pin thread to specific CPU core",
                "#ifdef __GLIBC__\n#ifndef __TERMUX__\n\t/* Pin thread to specific CPU core"
    end
    system "make", "install", "PREFIX=#{prefix}"

    bash_completion.install "misc/auto-completion/bash/nnn-completion.bash" => "nnn"
    zsh_completion.install "misc/auto-completion/zsh/_nnn"
    fish_completion.install "misc/auto-completion/fish/nnn.fish"

    pkgshare.install "misc/quitcd"
  end

  test do
    # Testing this curses app requires a pty
    require "pty"

    # nnn 5.3 aborts if XDG_CONFIG_HOME is set but not an accessible directory
    ENV["XDG_CONFIG_HOME"] = testpath

    (testpath/"testdir").mkdir
    PTY.spawn(bin/"nnn", testpath/"testdir") do |r, w, pid|
      w.write "q"
      output = if OS.mac?
        r.read
      else
        Process.wait(pid)
        r.read_nonblock(4096)
      end
      assert_match "~/testdir", output
    end
  end
end
