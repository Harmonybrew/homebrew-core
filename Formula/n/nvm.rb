class Nvm < Formula
  desc "Manage multiple Node.js versions"
  homepage "https://github.com/nvm-sh/nvm"
  url "https://github.com/nvm-sh/nvm/archive/refs/tags/v0.40.8.tar.gz"
  sha256 "7c5b2c4c78e6447b518860ead1f365056e9a03b3562903439bb401607b05a2ef"
  license "MIT"
  head "https://github.com/nvm-sh/nvm.git", branch: "master"

  if OS.ohos?
    # Hardcode the platform identifier to ensure this nvm can run
    # on any minimalist system environment (e.g., DockerHarmony).
    patch do
      file "Patches/nvm/0001-hardcode-platform.patch"
    end
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "db46fa7a88a2cc1eb06bb2bfe56a3717fe7a765822db9997e063c34a75f4883f"
  end

  deny_network_access!

  def install
    (prefix/"nvm.sh").write <<~SH
      # $NVM_DIR should be "$HOME/.nvm" by default to avoid user-installed nodes destroyed every update
      [ -z "$NVM_DIR" ] && export NVM_DIR="$HOME/.nvm"
      \\. #{libexec}/nvm.sh
      # "nvm exec" and certain 3rd party scripts expect "nvm.sh" and "nvm-exec" to exist under $NVM_DIR
      [ -e "$NVM_DIR" ] || mkdir -p "$NVM_DIR"
      [ -e "$NVM_DIR/nvm.sh" ] || ln -s #{opt_libexec}/nvm.sh "$NVM_DIR/nvm.sh"
      [ -e "$NVM_DIR/nvm-exec" ] || ln -s #{opt_libexec}/nvm-exec "$NVM_DIR/nvm-exec"
    SH
    libexec.install "nvm.sh", "nvm-exec"
    prefix.install_symlink libexec/"nvm-exec"
    bash_completion.install "bash_completion" => "nvm"
  end

  def caveats
    caveats = <<~EOS
      Please note that upstream has asked us to make explicit managing
      nvm via Homebrew is unsupported by them and you should check any
      problems against the standard nvm install method prior to reporting.
    EOS

    if OS.ohos?
      # nodejs.org/dist publishes no OpenHarmony builds; point users at a
      # third-party Node.js distribution source.
      caveats += <<~EOS

        On OpenHarmony, the support tier of Node.js is currently marked
        as "Experimental", so the official distribution source
        nodejs.org/dist does not publish OpenHarmony binaries. You must
        specify a third-party distribution source to install OpenHarmony
        builds via nvm:

          export NVM_NODEJS_ORG_MIRROR="https://ohos-node.com/dist"

        This distribution source is maintained by a third-party
        developer. It is maintained neither by the official Node.js
        project nor by the official Harmonybrew project, and Harmonybrew
        makes no security guarantees about it. Please use it with caution.
      EOS
    end

    caveats + <<~EOS

      You should create NVM's working directory if it doesn't exist:
        mkdir ~/.nvm

      Add the following to your shell profile e.g. ~/.profile or ~/.zshrc:
        export NVM_DIR="$HOME/.nvm"
        [ -s "#{opt_prefix}/nvm.sh" ] && \\. "#{opt_prefix}/nvm.sh"  # This loads nvm
        [ -s "#{opt_prefix}/etc/bash_completion.d/nvm" ] && \\. "#{opt_prefix}/etc/bash_completion.d/nvm"  # This loads nvm bash_completion

      You can set $NVM_DIR to any location, but leaving it unchanged from
      #{prefix} will destroy any nvm-installed Node installations
      upon upgrade/reinstall.

      Type `nvm help` for further information.
    EOS
  end

  test do
    output = pipe_output("NODE_VERSION=homebrewtest #{prefix}/nvm-exec 2>&1")
    refute_match(/No such file or directory/, output)
    refute_match(/nvm: command not found/, output)
    assert_match "N/A: version \"homebrewtest\" is not yet installed", output
  end
end
