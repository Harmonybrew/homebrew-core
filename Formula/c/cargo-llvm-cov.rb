class CargoLlvmCov < Formula
  desc "Cargo subcommand to easily use LLVM source-based code coverage"
  homepage "https://github.com/taiki-e/cargo-llvm-cov"
  # cannot use github tarball due to https://github.com/taiki-e/cargo-llvm-cov/pull/152#issuecomment-1107055622
  url "https://static.crates.io/crates/cargo-llvm-cov/cargo-llvm-cov-0.9.2.crate"
  sha256 "079b7461474a8fc030a9f7c8b00bdc7fa3e70bd69e408dbab156fdd7899b871e"
  license any_of: ["Apache-2.0", "MIT"]
  head "https://github.com/taiki-e/cargo-llvm-cov.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8388842813bdae6d40f42039e920111d55c2f287b111f021566ecbfc24617abd"
  end

  depends_on "rust" => :build
  depends_on "rustup" => :test
  depends_on "llvm" => :no_linkage if OS.ohos?

  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args

    if OS.ohos?
      # llvm is keg-only; expose its profiler tools to cargo-llvm-cov without
      # adding llvm to the build environment.
      libexec.install bin/"cargo-llvm-cov"
      (bin/"cargo-llvm-cov").unlink if (bin/"cargo-llvm-cov").exist?
      (bin/"cargo-llvm-cov").write_env_script libexec/"cargo-llvm-cov",
        LLVM_COV:      formula_opt_bin("llvm")/"llvm-cov",
        LLVM_PROFDATA: formula_opt_bin("llvm")/"llvm-profdata"
    end
  end

  test do
    # Show that we can use a different toolchain than the one provided by the `rust` formula.
    # https://github.com/Homebrew/homebrew-core/pull/134074#pullrequestreview-1484979359
    ENV.prepend_path "PATH", formula_opt_bin("rustup")
    system "rustup", "set", "profile", "minimal"
    system "rustup", "default", "beta"

    system "cargo", "new", "hello_world", "--lib"
    cd "hello_world" do
      system "cargo", "llvm-cov", "--html"
    end
    assert_path_exists testpath/"hello_world/target/llvm-cov/html/index.html"
  end
end
