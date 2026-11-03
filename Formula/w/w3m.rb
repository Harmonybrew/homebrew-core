class W3m < Formula
  desc "Pager/text based browser"
  homepage "https://w3m.sourceforge.net/"
  url "https://git.sr.ht/~rkta/w3m/archive/v0.5.6.tar.gz"
  sha256 "8dd652cd3f31817d68c7263c34eeffb50118c80be19e1159bf8cbf763037095e"
  license "w3m"
  compatibility_version 1
  head "https://git.sr.ht/~rkta/w3m", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "27b0f046663d257b789ad0085f245352b93132064ad5e81a21041dd74c926813"
  end

  depends_on "gettext" => :build
  depends_on "pkgconf" => :build
  depends_on "bdw-gc"
  depends_on "openssl@4"

  uses_from_macos "ncurses"

  on_macos do
    depends_on "gettext"
  end

  on_linux do
    depends_on "zlib-ng-compat"
  end

  if OS.ohos?
    # OHOS: libc.so does not export getpass(); add a /dev/tty implementation.
    patch do
      file "Patches/w3m/0001-ohos-getpass.patch"
    end
  end

  def install
    system "./configure", "--disable-image",
                          "--with-ssl=#{formula_opt_prefix("openssl@4")}",
                          *std_configure_args
    system "make", "install"
  end

  test do
    assert_match "DuckDuckGo", shell_output("#{bin}/w3m -dump https://duckduckgo.com")
  end
end
