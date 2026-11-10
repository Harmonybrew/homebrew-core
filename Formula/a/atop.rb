class Atop < Formula
  desc "Advanced system and process monitor for Linux using process events"
  homepage "https://www.atoptool.nl"
  url "https://github.com/Atoptool/atop/archive/refs/tags/v2.13.0.tar.gz"
  sha256 "5ee38c93afd64767a09a06698a0e90bfc390189a5058d245878a559d476d8572"
  license "GPL-2.0-or-later"
  revision 3
  head "https://github.com/Atoptool/atop.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6a6d56d79da459254afb4fb043ec1c36d84d4168c5469891bc3eec1dbed857c0"
  end

  depends_on "pkgconf" => :build
  depends_on "glib"
  depends_on :linux
  # muslext supplies qsort_r(3), which musl libc does not export.
  depends_on "muslext" if OS.ohos?
  depends_on "ncurses"
  depends_on "zlib-ng-compat"

  if OS.ohos?
    # OHOS kernel lacks System V IPC (semget/semop/semctl) and process
    # accounting (acct()); calling them triggers SIGSYS.
    patch do
      file "Patches/atop/0002-skip-process-accounting-on-ohos.patch"
    end
    # OHOS loadavg and procfs can expose different task sets.
    patch do
      file "Patches/atop/0003-size-task-buffer-from-visible-procfs-on-ohos.patch"
    end
    # Restore procfs scan parents when a protected entry denies chdir("..").
    patch do
      file "Patches/atop/0004-restore-procfs-scan-directory-on-ohos.patch"
    end
  end

  def install
    if OS.ohos?
      # ncurses 6.6 only declares wide-character functions when _XOPEN_SOURCE
      # is at least 500; drawbar.c defines it empty, so ask for them directly.
      ENV.append "CFLAGS", "-DNCURSES_WIDECHAR=1"
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      ENV.append "LIBS", "-lmuslext"
      # Only atopsar.c and showgeneric.c call qsort_r. Force-include the
      # minimal header for those objects rather than every source, which
      # would pull in <stddef.h> before each file's feature-test macros.
      system "make", "-e", "atopsar.o", "showgeneric.o",
             "CFLAGS=#{ENV["CFLAGS"]} -include muslext/qsort_r.h"
    end

    inreplace "version.h", /"$/, "-#{Utils.git_short_head}\"", global: false if build.head?
    # As this project does not use configure, we have to configure manually:
    ENV["BINPATH"] = bin.to_s
    ENV["SBINPATH"] = bin.to_s
    ENV["MAN1PATH"] = man1.to_s
    ENV["MAN5PATH"] = man5.to_s
    ENV["MAN8PATH"] = man8.to_s
    ENV["DEFPATH"] = "prev"
    ENV["LOGPATH"] = "prev"
    # It would try to install some files suid, which is not good for users:
    inreplace "Makefile", "chmod", "true"
    # RPM and Debian packages do not use the Makefile for users, but it ensures we forget nothing:
    system "make", "-e", "genericinstall"
  end

  test do
    assert_match "Version:", shell_output("#{bin}/atop -V")
    system bin/"atop", "1", "1"
    system bin/"atop", "-w", "atop.raw", "1", "1"
    system bin/"atop", "-r", "atop.raw", "-PCPU,DSK"
  end
end
