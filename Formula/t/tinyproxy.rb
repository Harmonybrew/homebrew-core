class Tinyproxy < Formula
  desc "HTTP/HTTPS proxy for POSIX systems"
  homepage "https://tinyproxy.github.io/"
  url "https://github.com/tinyproxy/tinyproxy/releases/download/1.11.3/tinyproxy-1.11.3.tar.xz"
  sha256 "f05644fdf1211ba13754a354bebed909b5b39371b12cce8563c46929a75bedf6"
  license "GPL-2.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3db597a53aaecba8dbfe12504a28e2074181f212efd4d4bab162e2ee53365da7"
  end

  depends_on "asciidoc" => :build
  depends_on "docbook-xsl" => :build

  allow_network_access! :test

  def install
    ENV["XML_CATALOG_FILES"] = "#{etc}/xml/catalog"

    args = %W[
      --disable-silent-rules
      --localstatedir=#{var}
      --sysconfdir=#{etc}
      --disable-regexcheck
      --enable-filter
      --enable-reverse
      --enable-transparent
    ]

    system "./configure", *args, *std_configure_args
    system "make", "install"

    # OHOS has no "nobody" account, so use its numeric UID/GID to keep
    # dropping privileges instead of failing before the daemon starts.
    if OS.ohos?
      inreplace etc/"tinyproxy/tinyproxy.conf",
                "User nobody\nGroup nobody\n",
                "User 65534\nGroup 65534\n"
    end

    (var/"log/tinyproxy").mkpath
    (var/"run/tinyproxy").mkpath
  end

  # `brew services` is unavailable on OHOS.
  unless OS.ohos?
    service do
      run [opt_bin/"tinyproxy", "-d"]
      keep_alive false
      working_dir HOMEBREW_PREFIX
    end
  end

  test do
    port = free_port
    cp etc/"tinyproxy/tinyproxy.conf", testpath/"tinyproxy.conf"
    inreplace testpath/"tinyproxy.conf", "Port 8888", "Port #{port}"

    pid =
      if OS.ohos?
        # OHOS test sessions do not reliably supervise the double-forked daemon,
        # so run it in the foreground that the test can signal directly.
        spawn bin/"tinyproxy", "-d", "-c", testpath/"tinyproxy.conf"
      else
        spawn bin/"tinyproxy", "-c", testpath/"tinyproxy.conf"
      end
    begin
      sleep 2
      assert_match "tinyproxy", shell_output("curl localhost:#{port}")
    ensure
      Process.kill("SIGINT", pid)
      Process.wait(pid)
    end
  end
end
