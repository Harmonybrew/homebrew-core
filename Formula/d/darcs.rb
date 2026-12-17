class Darcs < Formula
  desc "Distributed version control system that tracks changes, via Haskell"
  homepage "https://darcs.net/"
  url "https://hackage.haskell.org/package/darcs-2.18.6/darcs-2.18.6.tar.gz"
  sha256 "138948b8ab4f2823fcf82695e06bdea90bdd15d47a2f225ac76f378c217b31b7"
  license "GPL-2.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2de0d7f2c92a4a006f9b42b716ed37287d15776cb7127afbd818f54e3a4f46dc"
  end

  depends_on "cabal-install" => :build
  depends_on "ghc" => :build
  depends_on "gmp"

  uses_from_macos "libffi"
  uses_from_macos "ncurses"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  deny_network_access!

  def fetch
    # Workaround to build serialise with GHC 9.14, https://github.com/well-typed/cborg/issues/386
    # Also help resolver pick newer aeson for MonadFail fixes
    # OpenHarmony: clang 15 rejects the ARMv8 crypto target attributes crypton uses.
    system "cabal", "v2-configure", "--allow-newer=base", "--constraint=aeson>=1.4.4.0",
           *(["--constraint=crypton -use_target_attributes"] if OS.ohos?)

    system "cabal", "v2-update"
    system "cabal", "v2-install", "--only-download", *std_cabal_v2_args
  end

  def install
    system "cabal", "v2-install", *std_cabal_v2_args
  end

  test do
    mkdir "my_repo" do
      system bin/"darcs", "init"
      Pathname("foo").write "hello homebrew!"
      system bin/"darcs", "add", "foo"
      system bin/"darcs", "record", "-am", "add foo", "--author=homebrew"
    end
    system bin/"darcs", "get", "my_repo", "my_repo_clone"
    assert_equal "hello homebrew!", (testpath/"my_repo_clone/foo").read
  end
end
