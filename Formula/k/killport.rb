class Killport < Formula
  desc "Command-line tool to kill processes listening on a specific port"
  homepage "https://github.com/jkfran/killport"
  url "https://github.com/jkfran/killport/archive/refs/tags/v2.1.0.tar.gz"
  sha256 "ca16926f7b9afd833a6590e5999e010905ca313c3d8d42ac6dc2bf0b10734a5f"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "9a1d9e1e4b8f013915bc25d9eea30b52a77e8b8195ae63bdef3c2f426d3008cf"
  end

  depends_on "rust" => :build

  # `test do` block binds a local port.
  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args

    out_dir = Pathname.glob("target/release/**/killport.1").first.dirname.parent
    man1.install "#{out_dir}/man/killport.1"
    bash_completion.install "#{out_dir}/completions/killport.bash" => "killport"
    zsh_completion.install "#{out_dir}/completions/_killport"
    fish_completion.install "#{out_dir}/completions/killport.fish"
  end

  test do
    port = free_port
    shell_output("#{bin}/killport #{port}", 2)
  end
end
