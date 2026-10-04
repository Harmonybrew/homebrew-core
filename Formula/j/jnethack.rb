class Jnethack < Formula
  desc "Japanese localization of NetHack"
  homepage "https://github.com/jnethack/jnethack-release"
  # We use a git checkout to avoid patching the upstream NetHack tarball.
  url "https://github.com/jnethack/jnethack-release.git",
      tag:      "v5.0.0-0.2",
      revision: "25adee135c4bbd43ac8567664f600b565332435c"
  license "NGPL"
  head "https://github.com/jnethack/jnethack-release.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "889c595c165355826163c0f2a63a5a25e9d04caeee7558fe2fedbaf9c4e2d5f0"
  end

  uses_from_macos "bison" => :build
  uses_from_macos "flex" => :build
  uses_from_macos "ncurses"

  # Don't remove save folder
  skip_clean "libexec/save"

  # jNetHack 5.0 ships its Japanese sources but its Unix Makefiles no longer
  # compile or link them (the Windows nmake files still do).
  patch do
    file "Patches/jnethack/0001-unix-japanese-sources.patch"
  end

  # jNetHack 5.0 dropped the POSIX iconv define and the version_string_j
  # prototype/signature needed by the Japanese sources on Unix.
  patch do
    file "Patches/jnethack/0002-unix-japanese-defines.patch"
  end

  if OS.ohos?
    # HarmonyOS libc is not glibc but it does provide backtrace(3).
    patch do
      file "Patches/jnethack/0003-ohos-panictrace-libc.patch"
    end
  end

  def install
    # Build everything in-order; no multi builds.
    ENV.deparallelize
    ENV.O0

    # Enable wizard mode for all users
    inreplace "sys/unix/sysconf", /^WIZARDS=.*/, "WIZARDS=*"

    platform = OS.mac? ? "macOS.500" : "linux.500"

    # Only this file is touched by jNetHack, so don't switch on macOS versions
    inreplace "sys/unix/hints/#{platform}" do |s|
      s.change_make_var! "HACKDIR", libexec
      s.change_make_var! "CHOWN", "true"
      s.change_make_var! "CHGRP", "true"
      # Setting VAR_PLAYGROUND preserves saves across upgrades. With a bit of
      # work this could share leaderboards with English NetHack, however bones
      # and save files are much tricker. We could set those separately but
      # it's probably not worth the extra trouble. New curses backend is not
      # supported by jNetHack.
      s.gsub! "#NHCFLAGS+=-DEXTRA_SANITY_CHECKS",
              "NHCFLAGS+=-DVAR_PLAYGROUND='\"#{HOMEBREW_PREFIX}/share/jnethack\"'"
    end

    # NetHack 5.0 needs Lua. jNetHack records the supported Lua release in
    # submodules/CHKSUMS; use the Makefile helper to fetch and verify it.
    system "sh", "sys/unix/setup.sh", "sys/unix/hints/#{platform}"
    system "make", "fetch-lua"
    system "make", "install"
    bin.install_symlink libexec/"nethack" => "jnethack"
  end

  post_install_steps do
    mkdir_p "{{HOMEBREW_PREFIX}}/share/jnethack/save"
    touch "{{HOMEBREW_PREFIX}}/share/jnethack/xlogfile"
    touch "{{HOMEBREW_PREFIX}}/share/jnethack/logfile"
    touch "{{HOMEBREW_PREFIX}}/share/jnethack/perm"
    touch "{{HOMEBREW_PREFIX}}/share/jnethack/record"
    touch "{{HOMEBREW_PREFIX}}/share/jnethack/save/.keepme"
    set_permissions ["{{HOMEBREW_PREFIX}}/share/jnethack", "{{HOMEBREW_PREFIX}}/share/jnethack/save"], "g+w",
                    recursive: false
  end

  test do
    system bin/"jnethack", "-s"
    assert_match (HOMEBREW_PREFIX/"share/jnethack").to_s,
      shell_output("#{bin}/jnethack --showpaths")
  end
end
