class Lsof < Formula
  desc "Utility to list open files"
  homepage "https://github.com/lsof-org/lsof"
  url "https://github.com/lsof-org/lsof/archive/refs/tags/4.99.7.tar.gz"
  sha256 "bac1b0acbc50aede42fc97dffaa0b0475e97973e36a6351de5f349c6155afc68"
  license "lsof"
  revision 1

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ead2255b38a07d819e8c4f57bffedaf072ca1cf191c6235325c15aeffc508770"
  end

  keg_only :provided_by_macos

  on_linux do
    # groff provides `soelim`, which upstream uses to render the man page below.
    # The OHOS tap has no groff, so OHOS keeps the pre-rendered Lsof.8 install
    # (see the `if OS.ohos?` branch in `install`) and does not need this dependency.
    depends_on "groff" => :build unless OS.ohos?
    depends_on "libtirpc"
  end

  def install
    if OS.mac?
      ENV["LSOF_INCLUDE"] = MacOS.sdk_path/"usr/include"
      soelim = "mandoc_soelim"

      # Source hardcodes full header paths at /usr/include
      inreplace "lib/dialects/darwin/machine.h", "/usr/include", MacOS.sdk_path/"usr/include"
    else
      ENV["LSOF_INCLUDE"] = HOMEBREW_PREFIX/"include"
      soelim = "soelim"
    end

    ENV["LSOF_CC"] = ENV.cc
    ENV["LSOF_CCV"] = ENV.cxx

    mv "00README", "README"

    if OS.ohos?
      # OpenHarmony's netinet/tcp.h has TCP state constants (like glibc), but
      # Configure detects musl and falls through to <linux/tcp.h> which lacks them
      inreplace "lib/dialects/linux/dlsof.h",
                "defined(GLIBCV) || defined(__UCLIBC__) || defined(NEEDS_NETINET_TCPH)",
                "defined(GLIBCV) || defined(__UCLIBC__) || defined(NEEDS_NETINET_TCPH) || defined(__OHOS__)"
      # OpenHarmony lacks getrpcbynumber (legacy sunrpc, not provided by libtirpc).
      # Define HASNORPC_H to skip all RPC-dependent code paths
      inreplace "lib/dialects/linux/dlsof.h",
                "#    if !defined(HASNORPC_H)",
                "#    if defined(__OHOS__)\n#    define HASNORPC_H\n#    endif\n#    if !defined(HASNORPC_H)"
    end

    system "./Configure", "-n", OS.kernel_name.downcase

    system "make"
    bin.install "lsof"
    if OS.ohos?
      # groff/soelim is unavailable on OHOS; keep the original man-page install so
      # the OHOS build output is unchanged (upstream renders it via `soelim`).
      man8.install "Lsof.8"
    else
      (man8/"lsof.8").write Utils.safe_popen_read(soelim, "Lsof.8")
    end
  end

  test do
    (testpath/"test").open("w") do
      system bin/"lsof", testpath/"test"
    end
  end
end
