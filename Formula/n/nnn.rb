class Nnn < Formula
  desc "Tiny, lightning fast, feature-packed file manager"
  homepage "https://github.com/jarun/nnn"
  url "https://github.com/jarun/nnn/archive/refs/tags/v5.3.tar.gz"
  sha256 "79ee69f3ced7c0778d207df76b4d4d680636975ccda002eeb19d0917fcba3d36"
  license "BSD-2-Clause"
  revision 1
  head "https://github.com/jarun/nnn.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d5628b01ad0cecf914e4282730f25efa7bb027416fd2ed8454e43ae7beebc05d"
  end

  depends_on "gnu-sed"
  # muslext supplies fts(3) and pthread_setaffinity_np, which musl libc does not declare.
  depends_on "muslext" if OS.ohos?
  depends_on "ncurses"
  depends_on "readline"

  def install
    if OS.ohos?
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      ENV.append "LIBS", "-lmuslext"

      # Keep the thread-pinning block enabled; muslext/pthread_affinity.h
      # provides the pthread_setaffinity_np declaration and forwards it to libc.
      ENV.append "CFLAGS", "-D_GNU_SOURCE -include muslext/pthread_affinity.h"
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
