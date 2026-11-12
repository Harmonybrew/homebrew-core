class Observerward < Formula
  desc "Web application and service fingerprint identification tool"
  homepage "https://blog.kali-team.cn/projects/observer_ward/"
  url "https://github.com/emo-crab/observer_ward/archive/refs/tags/v2026.11.3.tar.gz"
  sha256 "1e1f571be683b6698fb3fdaaf89ecc902a0f4ce862462ce343f2f6357f2aa878"
  license "GPL-3.0-only"
  head "https://github.com/emo-crab/observer_ward.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "9ed03f8d792232f615e1a6ef5ae83770234a4ce140d51775127594ae45fa0f0d"
  end

  depends_on "pkgconf" => :build
  depends_on "protobuf" => :build
  depends_on "rust" => :build

  on_linux do
    depends_on "openssl@4"
  end

  if OS.ohos?
    # nix 0.28 treats only musl as using c_int ioctl request codes, while OHOS
    # libc also declares ioctl(2) with a c_int request, so patch the crate and
    # mount it as a path source for the offline build.
    resource "nix" do
      url "https://static.crates.io/crates/nix/nix-0.28.0.crate"
      sha256 "ab2156c4fce2f8df6c499cc1c763e4394b7482525bf2a9701c9d79d215f519e4"

      patch do
        file "Patches/observerward/0001-ohos-nix-ioctl-request-type.patch"
      end
    end
  end

  # Update to openssl 0.10.78 and openssl-sys 0.9.114 for minimum needed to use OpenSSL 4
  patch :DATA

  allow_network_access! :test

  def fetch
    if OS.ohos?
      # Re-resolve the patched crate while network access is still available so
      # the offline install uses vendor/nix instead of the registry copy.
      resource("nix").stage { (buildpath/"vendor/nix").install Dir["*"] }
      File.write(buildpath/"Cargo.toml", <<~EOS, mode: "a")
        [patch.crates-io]
        nix = { path = "vendor/nix" }
      EOS
      system "cargo", "update", "--package", "nix@0.28.0", "--precise", "0.28.0"
    end

    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    rm ".cargo/config.toml" # disable `+crc-static`
    system "cargo", "install", *std_cargo_args(path: "observer_ward")
  end

  test do
    system bin/"observer_ward", "-u"
    assert_match "0example", shell_output("#{bin}/observer_ward -t https://www.example.com/")
  end
end

__END__
diff --git a/Cargo.lock b/Cargo.lock
index d2a52ba..a4591b9 100644
--- a/Cargo.lock
+++ b/Cargo.lock
@@ -2298,9 +2298,9 @@ checksum = "9f7c3e4beb33f85d45ae3e3a1792185706c8e16d043238c593331cc7cd313b50"
 
 [[package]]
 name = "openssl"
-version = "0.10.76"
+version = "0.10.78"
 source = "registry+https://github.com/rust-lang/crates.io-index"
-checksum = "951c002c75e16ea2c65b8c7e4d3d51d5530d8dfa7d060b4776828c88cfb18ecf"
+checksum = "f38c4372413cdaaf3cc79dd92d29d7d9f5ab09b51b10dded508fb90bb70b9222"
 dependencies = [
  "bitflags",
  "cfg-if",
@@ -2345,9 +2345,9 @@ dependencies = [
 
 [[package]]
 name = "openssl-sys"
-version = "0.9.112"
+version = "0.9.114"
 source = "registry+https://github.com/rust-lang/crates.io-index"
-checksum = "57d55af3b3e226502be1526dfdba67ab0e9c96fc293004e79576b2b9edb0dbdb"
+checksum = "13ce1245cd07fcc4cfdb438f7507b0c7e4f3849a69fd84d52374c66d83741bb6"
 dependencies = [
  "cc",
  "libc",
