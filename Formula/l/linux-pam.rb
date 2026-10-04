class LinuxPam < Formula
  desc "Pluggable Authentication Modules for Linux"
  homepage "https://github.com/linux-pam/linux-pam"
  url "https://github.com/linux-pam/linux-pam/releases/download/v1.7.3/Linux-PAM-1.7.3.tar.xz"
  sha256 "2ce4765fd49df6693771ef2941f81e33d8ee14b94a81a5c7b369aa3b137b85a5"
  license any_of: ["BSD-3-Clause", "GPL-1.0-only"]
  head "https://github.com/linux-pam/linux-pam.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4ad159e22248c9054e73ce33e9881f657337c6362b09fbea47ed722e92021e63"
  end

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "libnsl"
  depends_on "libtirpc"
  depends_on "libxcrypt"
  # OHOS's musl has no libintl; gettext provides it for the -lintl link below.
  depends_on "gettext" if OS.ohos?
  depends_on :linux

  def install
    # OHOS uses musl, which does not implement the shadow password functions
    # linux-pam calls, so stub them out.
    if OS.ohos?
      ENV.append "CFLAGS", "-Dgetspnam(x)=((void*)0)"
      ENV.append "CFLAGS", "-Dsetspent()=((void)0)"
      ENV.append "CFLAGS", "-Dendspent()=((void)0)"
      ENV.append "CFLAGS", "-Dfgetspent(x)=((void*)0)"
      ENV.append "CFLAGS", "-Dfgetpwent(x)=((void*)0)"
      ENV.append "CFLAGS", "-Dputspent(x,y)=0"
      ENV.append "LDFLAGS", "-lintl"
    end

    args = ["--sysconfdir=#{etc}", "-Dvendordir=#{pkgshare}/security", "-Dsecuredir=#{lib}/security"]
    # OHOS has no documentation toolchain.
    args << "-Ddocs=disabled" if OS.ohos?
    system "meson", "setup", "build", *args, *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"
  end

  test do
    assert_match "Usage: #{sbin}/mkhomedir_helper <username>",
                 shell_output("#{sbin}/mkhomedir_helper 2>&1", 14)
  end
end
