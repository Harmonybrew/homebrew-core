class Openssh < Formula
  desc "OpenBSD freely-licensed SSH connectivity tools"
  homepage "https://www.openssh.com/"
  url "https://cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-10.6p2.tar.gz"
  mirror "https://cloudflare.cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-10.6p2.tar.gz"
  version "10.6p2"
  sha256 "9ae44872090cf2f06b3cf9ff147e7f16f309671340763ed2f99248398ae29d5b"
  license "SSH-OpenSSH"
  compatibility_version 1

  livecheck do
    url "https://ftp.openbsd.org/pub/OpenBSD/OpenSSH/portable/"
    regex(/href=.*?openssh[._-]v?(\d+(?:\.\d+)+(?:p\d+)?)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3749cb39d897ba5dfe4393d3d766d33a0150d5a4cdc9048c8a85d290d10fb566"
  end

  # Please don't resubmit the keychain patch option. It will never be accepted.
  # https://archive.is/hSB6d#10%25

  depends_on "pkgconf" => :build
  depends_on "ldns" unless OS.ohos?
  depends_on "libfido2" unless OS.ohos?
  depends_on "openssl@4"

  uses_from_macos "mandoc" => :build
  uses_from_macos "lsof" => :test unless OS.ohos?
  uses_from_macos "krb5" unless OS.ohos?
  uses_from_macos "libedit" unless OS.ohos?
  uses_from_macos "libxcrypt"

  on_linux do
    depends_on "linux-pam" unless OS.ohos?
    depends_on "zlib-ng-compat"
  end

  resource "com.openssh.sshd.sb" do
    url "https://raw.githubusercontent.com/apple-oss-distributions/OpenSSH/OpenSSH-268.100.4/com.openssh.sshd.sb"
    sha256 "a273f86360ea5da3910cfa4c118be931d10904267605cdd4b2055ced3a829774"
  end

  if OS.ohos?
    # Per-file patches for OHOS portability. Split so upstream version bumps
    # only reject the affected file(s) instead of a multi-file mega-patch.
    %w[
      config.guess config.sub pathnames.h defines.h
      auth.c authfile.c session.c ssh-agent.c sshd-auth.c sshd-session.c sshd.c
      auth2-pubkeyfile.c
      ssh.c ssh-keygen.c readconf.c servconf.c hostfile.c mux.c
      misc.c openbsd-compat_xcrypt.c scp.c platform.c
      cipher.c myproposal.h
      loginrec.c
      sftp-server-main.c
    ].each do |p|
      patch do
        file "Patches/openssh/#{p}.patch"
      end
    end
  end

  allow_network_access! :test

  def install
    if OS.ohos?
      # Replace placeholders before configure so compiled-in defaults point to
      # the Homebrew prefix rather than system paths.
      %w[pathnames.h defines.h ssh-agent.c sshd.c sshd-auth.c sshd-session.c].each do |file|
        next unless File.exist?(file)

        content = File.read(file)
        content.gsub!("@@HOMEBREW_PREFIX@@", HOMEBREW_PREFIX)
        File.write(file, content)
      end
    end

    ENV.append "CPPFLAGS", "-D__APPLE_SANDBOX_NAMED_EXTERNAL__" if OS.mac?

    args = if OS.ohos?
      %W[
        --sysconfdir=#{etc}/ssh
        --without-pam
        --without-ldns
        --without-libedit
        --without-kerberos5
        --without-shadow
        --with-ssl-dir=#{formula_opt_prefix("openssl@4")}
        --without-openssl-header-check
        --with-zlib=#{formula_opt_prefix("zlib-ng-compat")}
        --without-stackprotect
        --with-hardening=no
        --with-sandbox=no
        --disable-etc-default-login
        --disable-lastlog
        --disable-libutil
        --disable-pututline
        --disable-pututxline
        --disable-strip
        --disable-utmp
        --disable-utmpx
        --disable-wtmp
        --disable-wtmpx
        --with-pid-dir=#{var}/run
        --with-default-path=#{HOMEBREW_PREFIX}/bin
      ]
    else
      %W[
        --sysconfdir=#{etc}/ssh
        --with-ldns
        --with-libedit
        --with-kerberos5
        --with-pam
        --with-ssl-dir=#{formula_opt_prefix("openssl@4")}
        --with-security-key-builtin
      ]
    end

    args << "--with-privsep-path=#{var}/lib/sshd" if OS.linux?

    system "./configure", *args, *std_configure_args
    system "make"

    if OS.ohos?
      system "make", "install-nokeys"

      (var/"lib/sshd").mkpath
      (var/"run").mkpath

      # Remove stale .default files from previous installs so the fresh
      # config is installed directly, not as .default.
      Dir[etc/"ssh/*.default"].each { |file| File.delete(file) }

      # Always install a fresh config file so inreplace patterns match.
      (etc/"ssh/sshd_config").delete if (etc/"ssh/sshd_config").exist?
      (etc/"ssh/ssh_config").delete if (etc/"ssh/ssh_config").exist?
      etc.install "sshd_config" => "ssh/sshd_config"
      etc.install "ssh_config" => "ssh/ssh_config"
      (etc/"ssh").install "moduli" unless (etc/"ssh/moduli").exist?

      sshd_config = etc/"ssh/sshd_config"
      if sshd_config.exist?
        inreplace sshd_config, prefix, opt_prefix if File.read(sshd_config).include?(prefix.to_s)
        # The OHOS sandbox owns home-directory metadata, so OpenSSH's
        # StrictModes ownership checks are too restrictive.
        inreplace sshd_config, /^#?StrictModes yes$/, "StrictModes no"
        # OHOS has no PAM integration; expose public-key authentication only.
        inreplace sshd_config, /^#?PasswordAuthentication yes$/, "PasswordAuthentication no"
        inreplace sshd_config, /^#?Port 22$/, "Port 8022"
        inreplace sshd_config,
          %r{^Subsystem\s+sftp\s+/usr/libexec/sftp-server},
          "Subsystem\tsftp\t#{opt_libexec}/sftp-server"
      end
    else
      ENV.deparallelize
      system "make", "install-nokeys"

      buildpath.install resource("com.openssh.sshd.sb")
      (etc/"ssh").install "com.openssh.sshd.sb" => "org.openssh.sshd.sb"

      # Don't hardcode Cellar paths in configuration files.
      inreplace etc/"ssh/sshd_config", prefix, opt_prefix
    end

    bin.install_symlink bin/"ssh" => "slogin"
  end

  post_install_steps do
    unless_path_exists "lib/openssh/host-keys-migrated-v1", base: :var do
      mkdir_p "lib/openssh/host-keys-backup", base: :var
      set_permissions "lib/openssh/host-keys-backup", "0700", base: :var, recursive: false
      if_path_exists "ssh/ssh_host_dsa_key", base: :etc do
        move "ssh/ssh_host_dsa_key", "lib/openssh/host-keys-backup",
             source_base: :etc, target_base: :var, overwrite: false
      end
      if_path_exists "ssh/ssh_host_dsa_key.pub", base: :etc do
        move "ssh/ssh_host_dsa_key.pub", "lib/openssh/host-keys-backup",
             source_base: :etc, target_base: :var, overwrite: false
      end
      if_path_exists "ssh/ssh_host_ecdsa_key", base: :etc do
        move "ssh/ssh_host_ecdsa_key", "lib/openssh/host-keys-backup",
             source_base: :etc, target_base: :var, overwrite: false
      end
      if_path_exists "ssh/ssh_host_ecdsa_key.pub", base: :etc do
        move "ssh/ssh_host_ecdsa_key.pub", "lib/openssh/host-keys-backup",
             source_base: :etc, target_base: :var, overwrite: false
      end
      if_path_exists "ssh/ssh_host_ed25519_key", base: :etc do
        move "ssh/ssh_host_ed25519_key", "lib/openssh/host-keys-backup",
             source_base: :etc, target_base: :var, overwrite: false
      end
      if_path_exists "ssh/ssh_host_ed25519_key.pub", base: :etc do
        move "ssh/ssh_host_ed25519_key.pub", "lib/openssh/host-keys-backup",
             source_base: :etc, target_base: :var, overwrite: false
      end
      if_path_exists "ssh/ssh_host_mldsa44_ed25519_key", base: :etc do
        move "ssh/ssh_host_mldsa44_ed25519_key", "lib/openssh/host-keys-backup",
             source_base: :etc, target_base: :var, overwrite: false
      end
      if_path_exists "ssh/ssh_host_mldsa44_ed25519_key.pub", base: :etc do
        move "ssh/ssh_host_mldsa44_ed25519_key.pub", "lib/openssh/host-keys-backup",
             source_base: :etc, target_base: :var, overwrite: false
      end
      if_path_exists "ssh/ssh_host_rsa_key", base: :etc do
        move "ssh/ssh_host_rsa_key", "lib/openssh/host-keys-backup",
             source_base: :etc, target_base: :var, overwrite: false
      end
      if_path_exists "ssh/ssh_host_rsa_key.pub", base: :etc do
        move "ssh/ssh_host_rsa_key.pub", "lib/openssh/host-keys-backup",
             source_base: :etc, target_base: :var, overwrite: false
      end
      touch "lib/openssh/host-keys-migrated-v1", base: :var
    end

    # create unique host keys
    run "ssh-keygen", args: ["-A"], base: :bin

    if OS.ohos?
      # OHOS sandbox needs group-readable host keys.
      set_permissions "ssh/ssh_host_*_key", "0644", base: :etc, recursive: false
    end
  end

  if OS.ohos?
    def caveats
      <<~EOS
        OpenSSH has been installed.

        To SSH from this device to other servers (as ssh client):
          The ssh client works normally and supports password authentication.

        To allow other machines to SSH into this device (as sshd server):
          1. Start sshd as a background daemon:
             #{HOMEBREW_PREFIX}/sbin/sshd -p 8022

          2. Add your client's public key to ~/.ssh/authorized_keys on this device:
             mkdir -p ~/.ssh && echo "ssh-ed25519 AAAA..." >> ~/.ssh/authorized_keys

          3. Connect from your client machine:
             ssh ohos@<this-device-ip> -p 8022
             (any username works; use ohos as convention)

          4. To stop sshd:
             pkill sshd

          Existing host keys are backed up to:
            #{var}/lib/openssh/host-keys-backup
          and replaced with freshly generated keys on the first install.

          Important notes for server mode:
          * Password authentication is not supported by sshd on OHOS.
            You must use public key authentication instead.
          * Your remote login session will inherit the permissions of the
            local user who launched the sshd daemon.
      EOS
    end
  end

  test do
    (etc/"ssh").find do |pn|
      next unless pn.file?

      refute_match HOMEBREW_CELLAR.to_s, pn.read
    end

    assert_match "OpenSSH_", shell_output("#{bin}/ssh -V 2>&1")

    port = free_port
    if OS.ohos?
      pid = spawn sbin/"sshd", "-D", "-p", port.to_s
      begin
        sleep 2
        assert_path_exists "/proc/#{pid}/status" if File.exist?("/proc")

        # Exercise sshd -> sshd-session re-exec. OHOS has no "sshd" privilege
        # separation user, so checking the identification banner is important.
        require "socket"
        Timeout.timeout(10) do
          TCPSocket.open("127.0.0.1", port) do |socket|
            assert_match(/^SSH-2\.0-OpenSSH_/, socket.gets)
          end
        end
      ensure
        Process.kill("TERM", pid)
      end
    else
      spawn sbin/"sshd", "-D", "-p", port.to_s
      sleep 2
      assert_match "sshd", shell_output("lsof -i :#{port}")
    end
  end
end
