class Dynein < Formula
  desc "DynamoDB CLI"
  homepage "https://github.com/awslabs/dynein"
  license "Apache-2.0"
  revision 1

  stable do
    # TODO: Remove stable dependencies on next release and use head dependencies

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7a42bfc4cb75d6b831bbf2baebaad1dfb52d3954870beb2a49bd5144bfbd505b"
  end
    url "https://github.com/awslabs/dynein/archive/refs/tags/v0.3.0.tar.gz"
    sha256 "40be5866288f565ac00494910d5dbb266ca0c34d56d50d839bc2c2aad34dc470"

    depends_on "cmake" => :build # for libz-ng-sys crate

    uses_from_macos "bzip2"

    on_linux do
      depends_on "openssl@3" # need to build `openssl-sys`
    end
  end

  head do
    url "https://github.com/awslabs/dynein.git", branch: "main"

    depends_on "aws-lc"
  end

  depends_on "pkgconf" => :build
  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    ENV["AWS_LC_SYS_USE_SYSTEM"] = "1" if build.head?

    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match "To find all tables in all regions", shell_output("#{bin}/dy desc 2>&1", 1)
    assert_match version.to_s, shell_output("#{bin}/dy --version")
  end
end
