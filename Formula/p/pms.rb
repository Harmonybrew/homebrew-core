class Pms < Formula
  desc "Practical Music Search, an ncurses-based MPD client"
  homepage "https://kimtore.github.io/pms/"
  url "https://downloads.sourceforge.net/project/pms/pms/0.42/pms-0.42.tar.bz2"
  sha256 "96bf942b08cba10ee891a63eeccad307fd082ef3bd20be879f189e1959e775a6"
  license "MIT"
  revision 1

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6ab3f7af367faeb0e215aed858c0896d61589b0a9727233cbd504d07950e02a6"
  end

  depends_on "gettext" => :build unless OS.ohos?
  depends_on "pkgconf" => :build

  # HarmonyOS uses musl libc, which does not provide libintl, so gettext is still
  # needed at runtime there; upstream only declares the runtime dependency on macOS.
  depends_on "gettext" if OS.ohos?
  depends_on "glib"

  uses_from_macos "ncurses"

  on_macos do
    depends_on "gettext"
  end

  head do
    url "https://github.com/kimtore/pms.git", branch: "master"

    depends_on "go" => :build
  end

  def install
    if build.head?
      system "go", "build", *std_go_args(ldflags: "-X main.buildVersion=#{version}")
    else
      ENV.append "CXXFLAGS", "-include ctime" # workaround for old C++ code. Upstream switched to Go
      system "./configure", *std_configure_args
      system "make", "install"
    end
  end

  test do
    output = shell_output("#{bin}/pms -?", 4)
    assert_match "Practical Music Search v#{version}", output
  end
end
