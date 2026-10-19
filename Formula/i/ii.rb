class Ii < Formula
  desc "Minimalist IRC client"
  homepage "https://tools.suckless.org/ii/"
  url "https://dl.suckless.org/tools/ii-2.0.tar.gz"
  sha256 "4f67afcd208c07939b88aadbf21497a702ad0a07f9b5a6ce861f9f39ffe5425b"
  license "MIT"
  revision 1
  head "https://git.suckless.org/ii/", using: :git, branch: "master"

  livecheck do
    url "https://dl.suckless.org/tools/"
    regex(/href=.*?ii[._-]v?(\d+(?:\.\d+)*)\.t/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8a04bcf5d1fdcdd3ce7edb8d60a0bef81c7edd6c10e239a933aad8ba413fff23"
  end

  allow_network_access! :test

  # OHOS: getpwuid returns NULL (user not in /etc/passwd) and tmpfs
  # does not support mkfifo. Patch adds HOME env var fallback and uses
  # /data/storage/el2/base/files path for IPC directory.
  if OS.ohos?
    patch do
      file "Patches/ii/0001-ohos-getpwuid-fallback-and-mkfifo-path.patch"
    end
  end

  def install
    # macOS already provides strlcpy
    if OS.mac?
      inreplace "Makefile" do |s|
        s.gsub! "-D_DEFAULT_SOURCE -DNEED_STRLCPY", "-D_DEFAULT_SOURCE"
        s.gsub! "= strlcpy.o", "="
      end
    end

    system "make", "install", "PREFIX=#{prefix}"
  end

  test do
    port = free_port
    output = shell_output("#{bin}/ii -s localhost -p #{port} 2>&1", 1)
    assert_match "#{bin}/ii: could not connect to localhost:#{port}:", output.chomp
  end
end
