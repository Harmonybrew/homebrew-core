class SstpClient < Formula
  desc "SSTP (Microsoft's Remote Access Solution for PPP over SSL) client"
  homepage "https://gitlab.com/sstp-project/sstp-client"
  url "https://gitlab.com/sstp-project/sstp-client/-/releases/1.0.22/downloads/dist-gzip/sstp-client-1.0.22.tar.gz"
  sha256 "12c44094fd72170b1be43b5e14cc98669880f12e29a02607459c2bbcc10490de"
  license "GPL-2.0-or-later"
  version_scheme 1
  head "https://gitlab.com/sstp-project/sstp-client.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5d55244096959f0f20a89b6f29e58184c27adc78f1cad8dce526cf27baaa6c87"
  end

  depends_on "pkgconf" => :build
  depends_on "libevent"
  depends_on "openssl@4"

  deny_network_access!

  if OS.ohos?
    # OHOS is musl-based and its <strings.h> does not declare rindex(), so use
    # the equivalent strrchr() from <string.h> to avoid an undefined symbol.
    patch do
      file "Patches/sstp-client/0001-ohos-use-strrchr.patch"
    end
  end

  def install
    system "./configure", "--disable-silent-rules",
                          "--disable-ppp-plugin",
                          "--with-runtime-dir=#{var}/run/sstpc",
                          *std_configure_args
    system "make", "install"

    # Create a directory needed by sstpc for privilege separation
    (var/"run/sstpc").mkpath
  end

  def caveats
    <<~EOS
      sstpc reads PPP configuration options from /etc/ppp/options. If this file
      does not exist yet, type the following command to create it:

      sudo touch /etc/ppp/options
    EOS
  end

  test do
    system sbin/"sstpc", "--version"
  end
end
