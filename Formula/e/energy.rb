class Energy < Formula
  desc "CLI is used to initialize the Energy development environment tools"
  homepage "https://energye.github.io"
  url "https://github.com/energye/energy/archive/refs/tags/v2.5.6.tar.gz"
  sha256 "7dcc439e32a6b1723b7809175eb43856b7817899350bbf47f794b1103dfec69e"
  license "Apache-2.0"
  head "https://github.com/energye/energy.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "80dca8bd923da6281df5cb5fc5fa2bb90cbd5af377229495171063c2076b011f"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download", "-C", "cmd"
  end

  def install
    cd "cmd/energy" do
      system "go", "build", *std_go_args
    end
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/energy cli")

    assert_match "https://energy.yanghy.cn", shell_output("#{bin}/energy env")
  end
end
