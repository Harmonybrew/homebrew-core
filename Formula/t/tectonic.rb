class Tectonic < Formula
  desc "Modernized, complete, self-contained TeX/LaTeX engine"
  homepage "https://tectonic-typesetting.github.io/"
  url "https://github.com/tectonic-typesetting/tectonic/archive/refs/tags/tectonic@0.17.0.tar.gz"
  sha256 "30adda98f67dd5389844f6023adeeb54b5475c17a54b777900644468fbc9765d"
  license "MIT"
  revision 1
  head "https://github.com/tectonic-typesetting/tectonic.git", branch: "master"

  # As of writing, only the tags starting with `tectonic@` are release versions.
  # NOTE: The `GithubLatest` strategy cannot be used here because the "latest"
  # release on GitHub sometimes points to a tag that isn't a release version.
  livecheck do
    url :stable
    regex(/^tectonic@v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "517e6bc68e8aa032b15e0bb5fa6f11528d72a900c5aefd3b109f1a8858934514"
  end

  # Harmonybrew: the OHOS/musl build needs cmake; upstream does not depend on it.
  depends_on "cmake" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on "freetype"
  depends_on "graphite2"
  depends_on "harfbuzz"
  depends_on "icu4c@78"
  depends_on "libpng"

  # Harmonybrew: OHOS builds keep openssl@3 to avoid changing the evaluated
  # dependencies/build behavior of the existing formula and bottle.
  depends_on "openssl@3" if OS.ohos?

  on_linux do
    depends_on "fontconfig"
    depends_on "openssl@4" unless OS.ohos?
    depends_on "zlib-ng-compat"
  end

  # `test do` block downloads a TeX bundle
  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    ENV["MACOSX_DEPLOYMENT_TARGET"] = MacOS.version.to_s if OS.mac? # needed for CLT-only builds

    if OS.ohos?
      # Work around superenv breaking aws-lc-sys `-O0` needed to build CPU Jitter RNG
      ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1"
    end

    # Ensure that the `openssl` crate picks up the intended library.
    # https://crates.io/crates/openssl#manual-configuration
    # Harmonybrew: OHOS keeps openssl@3; upstream uses openssl@4 on Linux.
    if OS.ohos?
      ENV["OPENSSL_DIR"] = formula_opt_prefix("openssl@3")
    elsif OS.linux?
      ENV["OPENSSL_DIR"] = formula_opt_prefix("openssl@4")
    end

    system "cargo", "install", *std_cargo_args(features: "external-harfbuzz")
    bin.install_symlink bin/"tectonic" => "nextonic"
  end

  test do
    (testpath/"test.tex").write 'Hello, World!\bye'
    system bin/"tectonic", "-o", testpath, "--format", "plain", testpath/"test.tex"
    assert_path_exists testpath/"test.pdf", "Failed to create test.pdf"
    assert_match "PDF document", shell_output("file test.pdf")

    system bin/"nextonic", "new", "."
    system bin/"nextonic", "build"
    assert_path_exists testpath/"build/default/default.pdf", "Failed to create default.pdf"
  end
end
