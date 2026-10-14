class Ddclient < Formula
  desc "Update dynamic DNS entries"
  homepage "https://ddclient.net/"
  url "https://github.com/ddclient/ddclient/releases/download/v4.0.0/ddclient-4.0.0.tar.gz"
  sha256 "15c73d4b61e8e4974707379df1dbf15ab9f933835c6968947d2b56173388c6f0"
  license "GPL-2.0-or-later"
  revision 1

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b5b0ae1d7d84d67bf9a5124186183f199cddd187e3a27a6c10fb77eb6294428d"
  end

  head do
    url "https://github.com/ddclient/ddclient.git", branch: "main"

    depends_on "autoconf" => :build unless OS.ohos?
    depends_on "automake" => :build unless OS.ohos?
  end

  # OHOS builds from the GitHub source archive, which has no generated
  # `configure`, so the autotools are needed for stable builds too (upstream's
  # release tarball ships `configure` and only needs them for HEAD).
  depends_on "autoconf" => :build if OS.ohos?
  depends_on "automake" => :build if OS.ohos?

  uses_from_macos "perl"

  # OHOS keeps the Linux Perl module resources that upstream removed after
  # ddclient dropped IO::Socket::INET6/IO::Socket::SSL and Homebrew's Perl
  # started bundling JSON::PP; retain them so the OHOS build is unchanged.
  if OS.ohos?
    depends_on "openssl@4"
    depends_on "zlib-ng-compat"

    resource "IO::Socket::INET6" do
      url "https://cpan.metacpan.org/authors/id/S/SH/SHLOMIF/IO-Socket-INET6-2.73.tar.gz"
      sha256 "b6da746853253d5b4ac43191b4f69a4719595ee13a7ca676a8054cf36e6d16bb"
    end

    resource "IO::Socket::SSL" do
      url "https://cpan.metacpan.org/authors/id/S/SU/SULLR/IO-Socket-SSL-2.084.tar.gz"
      sha256 "a60d1e04e192363155329560498abd3412c3044295dae092d27fb6e445c71ce1"
    end

    resource "JSON::PP" do
      url "https://cpan.metacpan.org/authors/id/I/IS/ISHIGAKI/JSON-PP-4.16.tar.gz"
      sha256 "8bc2f162bafc42645c489905ad72540f0d3c284b360c96299095183c30cc9789"
    end

    resource "Net::SSLeay" do
      url "https://cpan.metacpan.org/authors/id/C/CH/CHRISN/Net-SSLeay-1.96.tar.gz"
      sha256 "ab213691685fb2a576c669cbc8d9266f8165a31563ad15b7c4030b94adfc0753"

      # Backport support for OpenSSL 4.0
      patch do
        url "https://github.com/radiator-software/p5-net-ssleay/commit/a55abab4a33b040fbd56cc18fde6c257af2928e2.patch?full_index=1"
        sha256 "dd0fab47cfb05393ba1124f0b3fcbdf43cb346212ca145beed5aa8af9dfbd12d"
        type :backport
        resolves "https://github.com/radiator-software/p5-net-ssleay/pull/553"
      end
    end
  end

  def install
    # OHOS builds from the source archive and must run autogen; upstream's
    # release tarball already ships the generated `configure`.
    system "./autogen" if build.head? || OS.ohos?

    if OS.ohos?
      ENV.prepend_create_path "PERL5LIB", libexec/"lib/perl5"
      ENV["PERL_MM_USE_DEFAULT"] = "1"
      ENV["OPENSSL_PREFIX"] = Formula["openssl@4"].opt_prefix

      resources.each do |r|
        r.stage do
          system "perl", "Makefile.PL", "INSTALL_BASE=#{libexec}"
          system "make", "install"
        end
      end
    end

    system "./configure", "--sysconfdir=#{etc}", "--localstatedir=#{var}", "CURL=curl", *std_configure_args
    system "make", "install", "CURL=curl"

    # Ensure uniform bottles across architectures
    inreplace bin/"ddclient" do |s|
      s.gsub!(%r{/(usr/local|opt/homebrew)}, HOMEBREW_PREFIX, audit_result: false)
    end

    # Install sample files
    inreplace "sample-ddclient-wrapper.sh", "/etc/ddclient/", "#{pkgetc}/"
    inreplace "sample-etc_cron.d_ddclient", "/usr/bin/ddclient", "#{opt_bin}/ddclient"

    doc.install %w[sample-ddclient-wrapper.sh sample-etc_cron.d_ddclient]
    bin.env_script_all_files(libexec/"bin", PERL5LIB: ENV["PERL5LIB"]) if OS.ohos?

    (var/"run").mkpath
    chmod "go-r", pkgetc/"ddclient.conf"
  end

  def caveats
    <<~EOS
      For ddclient to work, you will need to customise the configuration
      file at `#{pkgetc}/ddclient.conf`.

      Note: don't enable daemon mode in the configuration file; see
      additional information below.

      The next reboot of the system will automatically start ddclient.

      You can adjust the execution interval by changing the value of
      StartInterval (in seconds) in /Library/LaunchDaemons/#{launchd_service_path.basename}.
    EOS
  end

  service do
    run [opt_bin/"ddclient", "-file", etc/"ddclient/ddclient.conf"]
    run_type :interval
    interval 300
    require_root true
  end

  test do
    begin
      pid = spawn bin/"ddclient", "-file", pkgetc/"ddclient.conf", "-debug", "-verbose", "-noquiet"
      sleep 1
    ensure
      Process.kill "TERM", pid
      Process.wait
    end
    $CHILD_STATUS.success?

    assert_equal "0600", (pkgetc/"ddclient.conf").stat.mode.to_s(8)[-4..], "ddclient.conf permissions"
  end
end
