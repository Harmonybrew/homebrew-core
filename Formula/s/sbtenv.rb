class Sbtenv < Formula
  desc "Command-line tool for managing sbt environments"
  homepage "https://github.com/sbtenv/sbtenv"
  url "https://github.com/sbtenv/sbtenv/archive/refs/tags/version/0.0.24.tar.gz"
  sha256 "f483769e5467c718c9de72baa4eb3c679315e4f4a9ac02bb636996a63c28e3d5"
  license "MIT"
  head "https://github.com/sbtenv/sbtenv.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "a82157337ebda9adc489aa3e519e6579d5c01dda28e2225c200d661d9ab47278"
  end

  def install
    inreplace "libexec/sbtenv", "/usr/local", HOMEBREW_PREFIX
    prefix.install "bin", "completions", "libexec"
    prefix.install "plugins" => "default-plugins"

    bin.install_symlink prefix/"default-plugins/sbt-install/bin/sbtenv-install"
    prefix.install_symlink (var/"lib/sbtenv/plugins").mkpath
    prefix.install_symlink (var/"lib/sbtenv/versions").mkpath
  end

  # Var symlinks must be done in post install as bottling converts symlinks to real files
  post_install_steps do
    symlink "{{prefix}}/default-plugins/sbt-install", "{{var}}/lib/sbtenv/plugins/sbt-install", overwrite: true
  end

  test do
    shell_output("eval \"$(#{bin}/sbtenv init -)\" && sbtenv versions")
  end
end
