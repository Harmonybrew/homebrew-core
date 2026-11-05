class NetSnmp < Formula
  desc "Implements SNMP v1, v2c, and v3, using IPv4 and IPv6"
  homepage "http://www.net-snmp.org/"
  url "https://downloads.sourceforge.net/project/net-snmp/net-snmp/5.9.5.2/net-snmp-5.9.5.2.tar.gz"
  sha256 "16707719f833184a4b72835dac359ae188123b06b5e42817c00790d7dc1384bf"
  license all_of: ["MIT-CMU", "MIT", "BSD-3-Clause"]
  revision 2
  compatibility_version 1
  head "https://github.com/net-snmp/net-snmp.git", branch: "master"

  livecheck do
    url :stable
    regex(%r{url=.*?/net-snmp[._-]v?(\d+(?:\.\d+)+)\.t}i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3832ee84cdc78537f2e1dc461785dd10b8e5eb76a2a3f845a1265c6a64fd8682"
  end

  keg_only :provided_by_macos

  depends_on "openssl@4"

  on_arm do
    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build
  end

  # Fix -flat_namespace being used on x86_64 Big Sur and later.
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/387bb81ddd33238404a43182d6daf36de73247e9/Patches/libtool/configure-big_sur.diff"
    sha256 "35acd6aebc19843f1a2b3a63e880baceb0f5278ab1ace661e57a502d9d78c93c"
  end

  # Apply Debian patch to fix link failure: undefined reference to `run_shell_command'
  patch do
    on_linux do
      url "https://salsa.debian.org/debian/net-snmp/-/raw/27ec8dbccda7b9b2f78f38445b5735f0398384f3/debian/patches/makefile_trap_needs_agent"
      sha256 "b884acb45f79ab324fb31faa5a3a97bf7ced948177a2d888af9df8dd355aa6de"
      type :unofficial
      resolves "https://github.com/net-snmp/net-snmp/issues/434"
    end
  end

  def install
    args = [
      "--disable-debugging",
      "--enable-ipv6",
      "--with-defaults",
      "--with-persistent-directory=#{var}/db/net-snmp",
      "--with-logfile=#{var}/log/snmpd.log",
      "--with-mib-modules=host ucd-snmp/diskio",
      "--without-rpm",
      "--without-kmem-usage",
      "--disable-embedded-perl",
      "--without-perl-modules",
      "--with-openssl=#{formula_opt_prefix("openssl@4")}",
    ]

    system "autoreconf", "--force", "--install", "--verbose" if Hardware::CPU.arm?

    if OS.ohos?
      # The OHOS SDK's `utmpx.h` defines `struct utmpx` but does not declare
      # `getutxent()`, so `hr_system.c` fails to compile when `HAVE_UTMPX_H` is
      # set. Force the `utmp` API instead, which the SDK provides.
      ENV["ac_cv_header_utmpx_h"] = "no"
    end

    system "./configure", *args, *std_configure_args

    if OS.ohos?
      # The OHOS toolchain rejects the shared library because of the unresolved
      # symbols described below.
      # `libnetsnmptrapd` references symbols from `libnetsnmpagent` (e.g.
      # `send_v2trap`, `run_shell_command`), but the generated link rule only
      # links the mibs and snmp libraries; link the agent library explicitly so
      # the shared library has no unresolved symbols.
      inreplace "apps/Makefile", /^(\t\$\(LIB_LD_CMD\) \$@ \$\{LLIBTRAPD_OBJS\} \$\(MIBLIB\))/,
                "\\1 $(AGENTLIB)"
    end

    system "make"
    # Work around snmptrapd.c:(.text+0x1e0): undefined reference to `dropauth'
    ENV.deparallelize if OS.linux?
    system "make", "install"

    (var/"db/net-snmp").mkpath
    (var/"log").mkpath
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/snmpwalk -V 2>&1")
  end
end
