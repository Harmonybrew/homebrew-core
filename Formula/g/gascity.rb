class Gascity < Formula
  desc "Orchestration-builder SDK for multi-agent coding workflows"
  homepage "https://github.com/gastownhall/gascity"
  url "https://github.com/gastownhall/gascity/archive/refs/tags/v1.5.0.tar.gz"
  sha256 "b36a0e00e7bc6c0c4e759a0639b2d88ecd80c51f1c682fceb8d03ba56fbc9a2d"
  license "MIT"
  head "https://github.com/gastownhall/gascity.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "706f38ec5ac4237ee9cc41685519162894a2b05a03b83a3c70e3a1d5c61c578b"
  end

  depends_on "go" => :build
  depends_on "beads"
  depends_on "dolt"
  depends_on "icu4c@78"
  depends_on "jq"
  depends_on "tmux"

  on_macos do
    depends_on "flock"
  end

  conflicts_with "graphviz", because: "both install a `gc` binary"

  deny_network_access!

  def fetch
    if OS.ohos?
      # grpc v1.82.1 uses http2.TrailerPrefix which is excluded in
      # golang.org/x/net v0.54.0 on Go ≥1.27 (build constraint). Pin to v0.53.0.
      # HarmonyOS is built with that Go toolchain; the pin has to run here because
      # defining `fetch` makes the install phase network-denied.
      inreplace "go.mod", /^go\s+\S+$/, "\\0\nreplace golang.org/x/net => golang.org/x/net v0.53.0"
      system "go", "mod", "tidy"
    end

    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args(ldflags: "-X main.version=#{version}", output: bin/"gc"), "./cmd/gc"
  end

  test do
    (testpath/"city-template.toml").write <<~TOML
      [workspace]
      name = "brew-test"

      [beads]
      provider = "file"
    TOML

    ENV["GC_HOME"] = testpath/".gc-home"
    city = testpath/"brew-city"

    output = shell_output("#{bin}/gc init --skip-provider-readiness --file city-template.toml #{city} 2>&1", 1)
    assert_match "Initialized city \"brew-city\"", output
    assert_path_exists city/"city.toml"
    assert_path_exists city/"pack.toml"
    assert_path_exists city/".gc/beads.json"
    assert_match "name = \"brew-city\"", (city/".gc/site.toml").read
    assert_match "provider = \"file\"", (city/"city.toml").read
  end
end
