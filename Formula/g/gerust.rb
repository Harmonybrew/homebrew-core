class Gerust < Formula
  desc "Project generator for Rust backend projects"
  homepage "https://gerust.rs/"
  license "MIT"
  revision 1

  stable do
    url "https://github.com/mainmatter/gerust/archive/refs/tags/v0.0.6.tar.gz"
    sha256 "1036cc5461e91f775bf499575f2352cba8a91ac2c97d2b312bdc19601d300038"

    depends_on "openssl@3"
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "6cf8970c99e0c3b6fcc1ac7fb23794ad1a29d2bb45ee89caf3d2b32dba07477f"
  end

  head do
    url "https://github.com/mainmatter/gerust.git", branch: "main"

    depends_on "aws-lc"
  end

  depends_on "pkgconf" => :build
  depends_on "rust" => :build

  on_linux do
    depends_on "zlib-ng-compat"
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    if build.stable?
      ENV["OPENSSL_DIR"] = formula_opt_prefix("openssl@3")
    else
      ENV["AWS_LC_SYS_USE_SYSTEM"] = "1"
    end

    system "cargo", "install", *std_cargo_args
  end

  test do
    require "utils/linkage"

    assert_match version.to_s, shell_output("#{bin}/gerust --version")

    (testpath/"brewtest").mkpath
    output = shell_output("#{bin}/gerust brewtest --minimal 2>&1")
    assert_match "Could not generate project!", output

    [
      formula_opt_lib("openssl@3")/shared_library("libssl"),
      formula_opt_lib("openssl@3")/shared_library("libcrypto"),
    ].each do |library|
      assert Utils.binary_linked_to_library?(bin/"gerust", library),
             "No linkage with #{library.basename}! Cargo is likely using a vendored version."
    end
  end
end
