class Scamper < Formula
  desc "Advanced traceroute and network measurement utility"
  homepage "https://www.caida.org/catalog/software/scamper/"
  url "https://www.caida.org/catalog/software/scamper/code/scamper-cvs-20261214.tar.gz"
  sha256 "f666e0fcb2fde092edcb9be6fa8bf4b8d960f1f6fabb6c55618d8af824868f4d"
  license "GPL-2.0-only"

  livecheck do
    url "https://www.caida.org/catalog/software/scamper/code/?C=M&O=D"
    regex(/href=.*?scamper(?:-cvs)?[._-]v?(\d{6,8}[a-z]?)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "80bfa453e7ba663afa231e5d97edfaab072f6771703a75c832ca26491c5faa04"
  end

  depends_on "pkgconf" => :build
  depends_on "openssl@4"
  depends_on "xz" # for LZMA

  on_linux do
    depends_on "zlib-ng-compat"
  end

  allow_network_access! :test

  def install
    system "./configure", *std_configure_args
    system "make", "install"
  end

  test do
    expected = OS.mac? ? "dl_bpf_open_dev" : "scamper_privsep_init"
    assert_match expected, shell_output("#{bin}/scamper -i 127.0.0.1 2>&1", 1)
    assert_match version.to_s, shell_output("#{bin}/scamper -v")
  end
end
