class Hadolint < Formula
  desc "Smarter Dockerfile linter to validate best practices"
  homepage "https://github.com/hadolint/hadolint"
  url "https://github.com/hadolint/hadolint/archive/refs/tags/v2.17.0.tar.gz"
  sha256 "1ffecf2c5998df2d0650c4df0a283b409efe0794dd83d2b75614e15183863c99"
  license "GPL-3.0-only"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2cdaabff0dffc8591a92751b8a32b1663e142b7fb7256da7f26df714ff597908"
  end

  depends_on "cabal-install" => :build
  depends_on "ghc" => :build
  depends_on "gmp"

  uses_from_macos "libffi"
  uses_from_macos "xz"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  def install
    # Workaround for GHC 9.12 until https://github.com/phadej/puresat/pull/7
    # and base is updated in https://github.com/phadej/spdx
    # Workaround to build aeson with GHC 9.14, https://github.com/haskell/aeson/issues/1155
    # Harmonybrew: OHOS keeps this previously-imported, wider `--allow-newer` set so the
    # dependency resolution and the existing arm64_ohos bottle build unchanged.
    args = ["--allow-newer=base,containers,template-haskell"] if OS.ohos?

    # Workaround for GHC 9.14 until hadolint allows parallel >= 3.3
    args = ["--allow-newer=base,time"] unless OS.ohos?

    system "cabal", "v2-update"
    system "cabal", "v2-install", *args, *std_cabal_v2_args
  end

  test do
    df = testpath/"Dockerfile"
    df.write <<~DOCKERFILE
      FROM debian
    DOCKERFILE
    assert_match "DL3006", shell_output("#{bin}/hadolint #{df}", 1)
  end
end
