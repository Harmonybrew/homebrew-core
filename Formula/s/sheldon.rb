class Sheldon < Formula
  desc "Fast, configurable, shell plugin manager"
  homepage "https://sheldon.cli.rs"
  url "https://github.com/rossmacarthur/sheldon/archive/refs/tags/0.8.6.tar.gz"
  sha256 "125f84ee020b0801845b2a55b28049ca9b36fa54f0dc6b49abd3970c6f66498a"
  license any_of: ["Apache-2.0", "MIT"]
  revision 1
  head "https://github.com/rossmacarthur/sheldon.git", branch: "trunk"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "64db06c5c5e1adc5054039818ed1793b7b70b5b4ca3f92758ed74a7f2dde991f"
  end

  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on "libgit2"
  depends_on "libssh2"
  depends_on "openssl@4"

  # curl-config on ventura builds do not report http2 feature,
  # see discussions in https://github.com/Homebrew/homebrew-core/pull/197727
  # FIXME: We should be able to use macOS curl on Ventura, but `curl-config` is broken.
  uses_from_macos "curl", since: :sonoma

  # Support libgit2 2.0
  patch do
    url "https://github.com/rossmacarthur/sheldon/commit/676887d5db3f3dc674105870d70a80b722f372f2.patch?full_index=1"
    sha256 "e33479e99332e226a3c1548c3ec842a7fe9cb589b03252db9accd440ea26325c"
    type :unofficial
    resolves "https://github.com/rossmacarthur/sheldon/pull/206"
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    ENV["LIBGIT2_NO_VENDOR"] = "1"
    ENV["LIBSSH2_SYS_USE_PKG_CONFIG"] = "1"
    # Ensure the correct `openssl` will be picked up.
    ENV["OPENSSL_DIR"] = formula_opt_prefix("openssl@4")

    if OS.ohos?
      # OHOS links with --as-needed, which drops libcrypto because sheldon only
      # references libssl directly. Keep libcrypto as a direct dependency so the
      # upstream linkage test sees it.
      ENV.append "RUSTFLAGS", "-C link-arg=-Wl,--no-as-needed -C link-arg=-lcrypto"
    end

    system "cargo", "install", "--no-default-features", *std_cargo_args

    bash_completion.install "completions/sheldon.bash" => "sheldon"
    zsh_completion.install "completions/sheldon.zsh" => "_sheldon"
  end

  test do
    require "utils/linkage"

    touch testpath/"plugins.toml"
    system bin/"sheldon", "--config-dir", testpath, "--data-dir", testpath, "lock"
    assert_path_exists testpath/"plugins.lock"

    libraries = [
      formula_opt_lib("libgit2")/shared_library("libgit2"),
      formula_opt_lib("libssh2")/shared_library("libssh2"),
      formula_opt_lib("openssl@4")/shared_library("libssl"),
      formula_opt_lib("openssl@4")/shared_library("libcrypto"),
    ]
    libraries << (formula_opt_lib("curl")/shared_library("libcurl")) if OS.linux?

    libraries.each do |library|
      assert Utils.binary_linked_to_library?(bin/"sheldon", library),
             "No linkage with #{library.basename}! Cargo is likely using a vendored version."
    end
  end
end
