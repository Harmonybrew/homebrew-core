class Kaf < Formula
  desc "Modern CLI for Apache Kafka"
  homepage "https://github.com/birdayz/kaf"
  url "https://github.com/birdayz/kaf/archive/refs/tags/v1.0.0.tar.gz"
  sha256 "5e060aa5843aacd513733b4feb384de45711abf838c298eb646c6aab5c9ac1ab"
  license "Apache-2.0"
  head "https://github.com/birdayz/kaf.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "986b84c4f66f368bf5bc3fa9662139ff5d67cd9a13bcec91e158959fb60f5080"
  end

  depends_on "rust" => :build

  deny_network_access!

  if OS.ohos?
    # nix 0.29.0 does not recognize target_env = "ohos" and selects the wrong
    # cmsg_len type; mount the patched crate via [patch.crates-io] so the
    # offline build uses it.
    resource "nix" do
      url "https://static.crates.io/crates/nix/nix-0.29.0.crate"
      sha256 "71e2746dc3a24dd78b3cfcb7be93368c6de9963d30f43a6a73998a9cf4b17b46"

      patch do
        file "Patches/kaf/0001-ohos-nix-0.29.patch"
      end
    end
  end

  def fetch
    if OS.ohos?
      # Stage nix as a path source in buildpath, then re-resolve it while
      # network access is still allowed, so the offline build picks up the
      # patched crate instead of the copy in the cargo cache.
      resource("nix").stage { (buildpath/"vendor/nix").install Dir["*"] }
      File.write(buildpath/"Cargo.toml", <<~EOS, mode: "a")
        [patch.crates-io.nix]
        path = "vendor/nix"
      EOS
      system "cargo", "update", "--package", "nix@0.29.0", "--precise", "0.29.0"
    end

    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args(path: "crates/kaf-cli")

    system bin/"kaf", "generate", "man", man1
    generate_completions_from_executable(bin/"kaf", "completion")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/kaf --version")

    system bin/"kaf", "config", "add-cluster", "local", "-b", "localhost:9092"
    system bin/"kaf", "config", "use-cluster", "local"
    assert_equal "local\n", shell_output("#{bin}/kaf config current-context")
  end
end
