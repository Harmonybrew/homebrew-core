class Bench < Formula
  desc "Command-line benchmark tool"
  homepage "https://github.com/Gabriella439/bench"
  license "BSD-3-Clause"
  head "https://github.com/Gabriella439/bench.git", branch: "main"

  stable do
    url "https://hackage.haskell.org/package/bench-1.0.13/bench-1.0.13.tar.gz"
    sha256 "170c396f59e37851ed626c07756dc394841f7597895e691bf26049fee9725a6c"

    # Backport relaxed upper bound on text to build with GHC 9.10
    patch do
      url "https://github.com/Gabriella439/bench/commit/f7efa5225eda160ca1cf978dc0147db4e1902e3c.patch?full_index=1"
      sha256 "dc9895f4421274daa4e1aca04150b9e07eb48dbe5c11c1894aa9060081260342"
      type :backport
    end
    patch do
      url "https://github.com/Gabriella439/bench/commit/1c4b112436c3eb3e4e9cccaf60525fa4c40fd38e.patch?full_index=1"
      sha256 "df9192a1137883120580c9d1f51a2a742e099c28ad6733eca025bb606a71fdc6"
      type :backport
      resolves "https://github.com/Gabriella439/bench/pull/53"
    end
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b43bef645ece1402d9408c35fd56045c6786e348bc9d6cd21050f5e0de3b6836"
  end

  depends_on "cabal-install" => :build
  depends_on "ghc" => :build
  depends_on "gmp"

  uses_from_macos "libffi"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  deny_network_access!

  def fetch
    system "cabal", "v2-update"
    system "cabal", "v2-install", "--only-download", *std_cabal_v2_args
  end

  def install
    if OS.ohos?
      # The OHOS SDK ships `libc++.so` as a linker script (`INPUT(-lc++_shared)`),
      # which GHC's RTS linker cannot follow, so linking the C++ stdlib fails with
      # "Error loading shared library -lc++_shared". GHC pulls it in through the
      # virtual `system-cxx-std-lib` package; point that at the real shared object.
      cxx_conf = Pathname.glob("#{formula_opt_lib("ghc")}/ghc-*/lib/package.conf.d/system-cxx-std-lib-1.0.conf").first
      if cxx_conf&.exist?
        inreplace cxx_conf, /^extra-libraries:.*$/, "extra-libraries:      c++_shared"
        # GHC reads the compiled `package.cache`, not the .conf text, so refresh it.
        system formula_opt_bin("ghc")/"ghc-pkg", "recache"
      end
    end

    system "cabal", "v2-install", *std_cabal_v2_args
  end

  test do
    assert_match(/time\s+[0-9.]+/, shell_output("#{bin}/bench pwd"))
  end
end
