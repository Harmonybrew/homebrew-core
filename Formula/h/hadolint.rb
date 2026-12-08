class Hadolint < Formula
  desc "Smarter Dockerfile linter to validate best practices"
  homepage "https://github.com/hadolint/hadolint"
  url "https://github.com/hadolint/hadolint/archive/refs/tags/v2.16.1.tar.gz"
  sha256 "108a295a4fc9f73f3422abb6c53084503e22a97932538f6c35302c0a9b6e121b"
  license "GPL-3.0-only"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3a72396b2541c56f7addbd5703f1829459fd285c43c5191b486caf605bcd8767"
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
