class Micro < Formula
  desc "Modern and intuitive terminal-based text editor"
  homepage "https://github.com/micro-editor/micro"
  url "https://github.com/zyedidia/micro.git",
      tag:      "v2.0.15",
      revision: "6a62575bcfdf4965f187eedafceb3400316e612b"
  license "MIT"
  head "https://github.com/micro-editor/micro.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "bb7faba58db964f335b1e4ef44515914d6d7c4a79be5a71833b8a8288d4db63a"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
    # the `build-tags` target's fetch-tags step, moved to the fetch phase
    system "git", "fetch", "--tags", "--force"
  end

  def install
    system "make", "build"
    bin.install "micro"
    man1.install "assets/packaging/micro.1"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/micro -version")
  end
end
