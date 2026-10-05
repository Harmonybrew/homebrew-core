class Gastown < Formula
  desc "Multi-agent workspace manager"
  homepage "https://github.com/gastownhall/gastown"
  url "https://github.com/steveyegge/gastown/archive/refs/tags/v1.2.1.tar.gz"
  sha256 "f5c5efcdc1ecc40f2b8efb95a5826f88ba6196137bc2e919d60a39b42cf446ba"
  license "MIT"
  head "https://github.com/gastownhall/gastown.git", branch: "main"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "42996ff09cec93f29b65f53da0879287b459133193f28732f790fd0849a7b1b4"
  end

  depends_on "go" => :build
  depends_on "beads"
  depends_on "icu4c@78"

  conflicts_with "genometools", "libslax", because: "both install `gt` binaries"

  if OS.ohos?
    # Harmonybrew-only tap patch (upstream homebrew-core carries no patch here):
    # gastown 1.2.1 seeds the town schema through the embedded beads SDK, which
    # leaves tables in Dolt's working set; the bd shipped in this tap then
    # refuses to run schema migrations over dirty tables and aborts `bd init`.
    # Reconcile the working set before `bd init`.
    patch do
      file "Patches/gastown/0001-reconcile-dolt-working-set-before-bd-init.patch"
    end
  end

  def install
    ldflags = %W[
      -s -w
      -X github.com/steveyegge/gastown/internal/cmd.Version=#{version}
      -X github.com/steveyegge/gastown/internal/cmd.Build=#{tap.user}
      -X github.com/steveyegge/gastown/internal/cmd.Commit=#{tap.user}
      -X github.com/steveyegge/gastown/internal/cmd.Branch=v#{version}
    ]
    system "go", "build", *std_go_args(ldflags:), "./cmd/gt"
    bin.install_symlink "gastown" => "gt"

    generate_completions_from_executable(bin/"gt", shell_parameter_format: :cobra)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/gt version")

    system "dolt", "config", "--global", "--add", "user.name", "BrewTestBot"
    system "dolt", "config", "--global", "--add", "user.email", "BrewTestBot@test.com"

    system bin/"gt", "install", "--dolt-port", free_port.to_s
    assert_path_exists testpath/"mayor"
  end
end
