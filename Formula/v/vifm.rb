class Vifm < Formula
  desc "Ncurses-based file manager with vi-like keybindings"
  homepage "https://vifm.info/"
  url "https://github.com/vifm/vifm/releases/download/v0.14.5/vifm-0.14.5.tar.bz2"
  sha256 "5de33fd6637ce91cdce162358ec393f6fe5e9734deb1833ea16776d619960422"
  license "GPL-2.0-or-later"
  head "https://github.com/vifm/vifm.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8cf84de45c3dfa14b179bd431d8cb7fae879ff09017f396e0b7c14a30cdf881e"
  end

  depends_on "ncurses"

  uses_from_macos "mandoc" => :build

  deny_network_access!

  def install
    args = %W[
      --with-curses=#{formula_opt_prefix("ncurses")}
      --without-gtk
      --without-libmagic
      --without-X11
    ]

    system "./configure", *args, *std_configure_args
    system "make"
    ENV.deparallelize { system "make", "install" }
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/vifm --version")
  end
end
