class Ouch < Formula
  desc "Painless compression and decompression for your terminal"
  homepage "https://github.com/ouch-org/ouch"
  url "https://github.com/ouch-org/ouch/archive/refs/tags/0.8.3.tar.gz"
  sha256 "f695393cbbd89cf5a2095c32235e585a85432ccfb902c78d2a2e9787abbb439c"
  license "MIT"
  revision 1
  head "https://github.com/ouch-org/ouch.git", branch: "main"

  # There can be a notable gap between when a version is tagged and a
  # corresponding release is created, so we check the "latest" release instead
  # of the Git tags.
  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4725d84157d277000877c333acdee2ce277ef54357e9bb20171fe4305923a962"
  end

  depends_on "cmake" => :build
  depends_on "rust" => :build

  uses_from_macos "llvm" => :build
  uses_from_macos "bzip2"
  uses_from_macos "xz"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  if OS.ohos?
    # unrar-ng-sys hard-codes libstdc++ for Linux targets in its FFI link
    # attribute, but OHOS only provides libc++. Patch the crate source and mount
    # it via [patch.crates-io] so the offline build uses the patched copy.
    resource "unrar-ng-sys" do
      url "https://static.crates.io/crates/unrar-ng-sys/unrar-ng-sys-0.7.6.crate"
      sha256 "afa06861a15d69012d3c1035510e9ca416031ae37b6d27bb7e3ab1a2984e1230"
    end
  end

  deny_network_access!

  def fetch
    if OS.ohos?
      # Stage unrar-ng-sys as a path source in buildpath, then re-resolve it
      # while network access is still allowed, so the offline build picks up
      # the patched crate instead of the copy in the cargo cache.
      resource("unrar-ng-sys").stage { (buildpath/"vendor/unrar-ng-sys").install Dir["*"] }
      File.write(buildpath/"Cargo.toml", <<~EOS, mode: "a")
        [patch.crates-io]
        unrar-ng-sys = { path = "vendor/unrar-ng-sys" }
      EOS
      system "patch", "-p1", "-d", "vendor/unrar-ng-sys",
             "-i", tap.path/"Patches/ouch/0001-ohos-unrar-ng-sys-libcxx.patch"
      system "cargo", "update", "--package", "unrar-ng-sys@0.7.6", "--precise", "0.7.6"
    end

    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # for completion and manpage generation
    ENV["OUCH_ARTIFACTS_FOLDER"] = buildpath

    system "cargo", "install", *std_cargo_args

    bash_completion.install "ouch.bash" => "ouch"
    fish_completion.install "ouch.fish"
    zsh_completion.install "_ouch"

    man1.install Dir["*.1"]
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/ouch --version")

    (testpath/"file1").write "Hello"
    (testpath/"file2").write "World!"

    %w[tar zip 7z tar.bz2 tar.bz3 tar.lz4 tar.gz tar.xz tar.zst tar.sz tar.br].each do |format|
      system bin/"ouch", "compress", "file1", "file2", "archive.#{format}"
      assert_path_exists testpath/"archive.#{format}"

      system bin/"ouch", "decompress", "-y", "archive.#{format}", "--dir", testpath/format
      assert_equal "Hello", (testpath/format/"file1").read
      assert_equal "World!", (testpath/format/"file2").read
    end
  end
end
