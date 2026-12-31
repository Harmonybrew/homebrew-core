class GitDelta < Formula
  desc "Syntax-highlighting pager for git and diff output"
  homepage "https://dandavison.github.io/delta/"
  url "https://github.com/dandavison/delta/archive/refs/tags/0.25.0.tar.gz"
  sha256 "01039e7f14e2a42c79498b188291f8a739153848fd2b8a0e1613102cb4a940fe"
  license "MIT"
  revision 1
  compatibility_version 1
  head "https://github.com/dandavison/delta.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "dbc55d392953799d09d03a4249b0213bcdef4f76de80ad31bc140ce5c2b259e2"
  end
  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on "libgit2@1.9" # TODO: migrate to `libgit2`, https://github.com/dandavison/delta/issues/2498
  depends_on "oniguruma"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  deny_network_access!

  if OS.ohos?
    # OHOS uses target_env "ohos", which nix 0.27 (pulled in by ctrlc 3.4)
    # does not recognize. Raise the ctrlc requirement, then let Cargo
    # regenerate the lock with nix 0.32, which supports OHOS.
    patch do
      file "Patches/git-delta/0001-ohos-use-nix-with-ohos-support.patch"
    end
  end

  def fetch
    if OS.ohos?
      system "cargo", "update", "--package", "ctrlc", "--precise", "3.5.3"
    end
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    ENV["LIBGIT2_NO_VENDOR"] = "1"
    ENV["RUSTONIG_SYSTEM_LIBONIG"] = "1"

    system "cargo", "install", *std_cargo_args

    pkgshare.install "themes.gitconfig"

    generate_completions_from_executable(bin/"delta", "--generate-completion")
  end

  test do
    assert_match "delta #{version}", shell_output("#{bin}/delta --version")

    # Create a test repo
    system "git", "init"
    (testpath/"test.txt").write("Hello, Homebrew!")
    system "git", "add", "test.txt"
    system "git", "commit", "-m", "Initial commit"
    (testpath/"test.txt").append_lines("Hello, Delta!")
    system "git", "add", "test.txt"
    system "git", "commit", "-m", "Update test.txt"

    # Test delta with git log using pipe_output
    git_log_output = shell_output("git log -p --color=always")
    output = pipe_output(bin/"delta", git_log_output)
    assert_match "Hello, Delta!", output
  end
end
