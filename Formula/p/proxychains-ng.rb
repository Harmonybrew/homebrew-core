class ProxychainsNg < Formula
  desc "Hook preloader"
  homepage "https://github.com/rofl0r/proxychains-ng"
  license "GPL-2.0-or-later"
  head "https://github.com/rofl0r/proxychains-ng.git", branch: "master"

  stable do
    url "https://github.com/rofl0r/proxychains-ng/archive/refs/tags/v4.18.tar.gz"
    sha256 "23000aaeee4702048580d9f4ed46cf1ce07917f6e3b8a08334df48fd74b66453"
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "da957b2a3699e9681c91a787d49dc1a64dd69b75aade0558042288c9447832f2"
  end

  deny_network_access!

  def install
    system "./configure", *std_configure_args, "--sysconfdir=#{etc}"
    system "make"
    system "make", "install"
    system "make", "install-config"
  end

  test do
    assert_match "config file found", shell_output("#{bin}/proxychains4 test 2>&1", 1)
  end
end
