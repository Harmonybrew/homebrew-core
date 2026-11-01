class Mkcue < Formula
  desc "Generate a CUE sheet from a CD"
  homepage "https://packages.debian.org/sid/mkcue"
  url "https://deb.debian.org/debian/pool/main/m/mkcue/mkcue_1.orig.tar.gz"
  sha256 "2aaf57da4d0f2e24329d5e952e90ec182d4aa82e4b2e025283e42370f9494867"
  license "LGPL-2.1-or-later"

  livecheck do
    url :homepage
    regex(/href=.*?mkcue[._-]v?(\d+(?:\.\d+)*)\.orig\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "1d951ccec39a2a11e6592b0d5433877fed1b6cf2e6e39be2fb47fea3e49ab407"
  end

  def install
    ENV.cxx11
    args = []
    # Help old config scripts identify arm64 linux
    args << "--build=aarch64-unknown-linux-gnu" if OS.linux? && Hardware::CPU.arm? && Hardware::CPU.is_64_bit?

    system "./configure", *args, *std_configure_args
    bin.mkpath
    system "make", "install"
  end

  test do
    touch testpath/"test"

    if OS.ohos?
      # OHOS has no CD-ROM device, so reading the dummy file as a TOC fails.
      assert_match "Cannot read table of contents", shell_output("#{bin}/mkcue test 2>&1", 2)
    else
      system bin/"mkcue", "test" unless ENV["HOMEBREW_GITHUB_ACTIONS"]

      if ENV["HOMEBREW_GITHUB_ACTIONS"]
        if OS.mac?
          system bin/"mkcue", "test"
        elsif OS.linux?
          assert_match "Cannot read table of contents", shell_output("#{bin}/mkcue test 2>&1", 2)
        end
      end
    end
  end
end
