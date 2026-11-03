class Lnav < Formula
  desc "Curses-based tool for viewing and analyzing log files"
  homepage "https://lnav.org/"
  url "https://github.com/tstack/lnav/releases/download/v0.14.1/lnav-0.14.1.tar.gz"
  sha256 "870c896a6973e1e973007be1d66bba3aef23b2aa68411fb5cc85bb7dd21a7fb0"
  license "BSD-2-Clause"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6cb6c09ad118b638c7ceaa0b6ed15b37475fd4b635a5e04641c1d688db92a5a0"
  end

  head do
    url "https://github.com/tstack/lnav.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "re2c" => :build
  end

  depends_on "rust" => :build
  depends_on "libarchive"
  depends_on "libunistring"
  depends_on "pcre2"
  depends_on "sqlite"

  uses_from_macos "bzip2"
  uses_from_macos "curl"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  deny_network_access!

  if OS.ohos?
    # OHOS uses musl libc, which has no pthread_cancel().  The bundled
    # notcurses code references it when destroying fd-plane threads, so add
    # a small compatibility stub to keep the final link working.
    patch do
      file "Patches/lnav/0001-ohos-musl-pthread-cancel.patch"
    end
  end

  def fetch
    cd "src/third-party/lnav-rs-ext" do
      system "cargo", "fetch", *std_cargo_fetch_args
    end
  end

  def install
    system "./autogen.sh" if build.head?
    if OS.ohos?
      # The OHOS Rust target gets the local timezone from the NDK time service
      # library; the C++ link does not inherit Rust's native link directive.
      system "./configure", "--with-sqlite3=#{formula_opt_prefix("sqlite")}",
                            "--with-libarchive=#{formula_opt_prefix("libarchive")}",
                            "LIBS=-ltime_service_ndk",
                            *std_configure_args
    else
      system "./configure", "--with-sqlite3=#{formula_opt_prefix("sqlite")}",
                            "--with-libarchive=#{formula_opt_prefix("libarchive")}",
                            *std_configure_args
    end
    system "make", "install", "V=1"
  end

  test do
    system bin/"lnav", "-V"

    assert_match "col1", pipe_output("#{bin}/lnav -n -c ';from [{ col1=1 }] | take 1'", "foo")
  end
end
