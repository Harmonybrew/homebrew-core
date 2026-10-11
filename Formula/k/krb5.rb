class Krb5 < Formula
  desc "Network authentication protocol"
  homepage "https://web.mit.edu/kerberos/"
  url "https://kerberos.org/dist/krb5/1.22/krb5-1.22.2.tar.gz"
  mirror "http://fresh-center.net/linux/misc/krb5-1.22.2.tar.gz"
  sha256 "3243ffbc8ea4d4ac22ddc7dd2a1dc54c57874c40648b60ff97009763554eaf13"
  # From Fedora: https://src.fedoraproject.org/rpms/krb5/blob/rawhide/f/krb5.spec
  license all_of: [
    "BSD-2-Clause",
    "BSD-2-Clause-first-lines",
    "BSD-3-Clause",
    "BSD-4-Clause",
    "Brian-Gladman-2-Clause",
    "CMU-Mach-nodoc",
    "FSFULLRWD",
    "HPND",
    "HPND-export2-US",
    "HPND-export-US",
    "HPND-export-US-acknowledgement",
    "HPND-export-US-modify",
    "ISC",
    "MIT",
    "MIT-CMU",
    "OLDAP-2.8",
    "OpenVision",
    any_of: ["BSD-2-Clause", "GPL-2.0-or-later"],
  ]
  revision 2
  compatibility_version 1

  livecheck do
    url :homepage
    regex(/Current release: .*?>krb5[._-]v?(\d+(?:\.\d+)+)</i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4bbb247b7b1de27b664ff450cc459ad775c1c85c8e49e332074321fb18bad8c9"
  end

  keg_only :provided_by_macos

  depends_on "openssl@4"

  uses_from_macos "bison" => :build

  on_linux do
    # keyutils is not part of the OpenHarmony build.
    depends_on "keyutils" unless OS.ohos?
  end

  # Add support for OpenSSL 4
  patch do
    url "https://github.com/krb5/krb5/commit/ceee5d558a2be93a9b2df717be1ea42c5d83ee51.patch?full_index=1"
    sha256 "f7af91992fa6c825a4d42bcc138cd521aa8b98d723f9301c3d39acc4e780d249"
    type :backport
  end

  def install
    cd "src" do
      if OS.ohos?
        # musl/OHOS has no glibc `_res.defdname`, so drop the resolver-search branch.
        inreplace "lib/krb5/os/dnsglue.c",
                  "((_res.defdname == NULL) ? NULL : strdup(_res.defdname))",
                  "NULL"
        # OpenHarmony installs krb5.conf into the shared etc rather than the keg.
        system "./configure", "--disable-nls",
                              "--disable-silent-rules",
                              "--without-system-verto",
                              "--sysconfdir=#{etc}",
                              *std_configure_args
      else
        system "./configure", "--disable-nls",
                              "--disable-silent-rules",
                              "--without-system-verto",
                              *std_configure_args
      end
      system "make"
      system "make", "install"
    end

    if OS.ohos?
      # OpenHarmony: write a minimal global krb5.conf pointing at the runtime ccache.
      (etc/"krb5.conf").write <<~EOS
        [libdefaults]
            default_ccache_name = FILE:#{var}/krb5/ccache
            dns_lookup_realm = false
            dns_lookup_kdc = false
      EOS
    end
  end

  test do
    system bin/"krb5-config", "--version"
    assert_match include.to_s, shell_output("#{bin}/krb5-config --cflags")
  end
end
