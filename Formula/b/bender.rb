class Bender < Formula
  desc "Dependency management tool for hardware projects"
  homepage "https://github.com/pulp-platform/bender"
  url "https://github.com/pulp-platform/bender/archive/refs/tags/v0.31.0.tar.gz"
  sha256 "7b03dc86a8dcd43b278f84758af287eeb3194bdb707f30ddf9f879e05ab10b7c"
  license any_of: ["Apache-2.0", "MIT"]
  head "https://github.com/pulp-platform/bender.git", branch: "master"

  # OHOS's SDK lacks full C++20 support, so newer bender releases (which pull in the
  # `bender-slang` crate) cannot be packaged here. Keep the pin OHOS-only so that the
  # upstream autobump behaviour is preserved on non-OHOS platforms.
  no_autobump! because: "newer version requires ohos-sdk with full c++20 support" if OS.ohos?

  bottle do
    rebuild 2
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5c2e3d6310572bca65597176c21d05faebb22bc7034d0ae6ecbceb53206868a9"
  end

  depends_on "rust" => :build

  def install
    system "cargo", "install", *std_cargo_args

    generate_completions_from_executable(bin/"bender", "completion", shells: [:bash, :zsh, :fish, :pwsh])
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/bender --version")

    system bin/"bender", "init"
    assert_match "manifest format `Bender.yml`", (testpath/"Bender.yml").read
  end
end
