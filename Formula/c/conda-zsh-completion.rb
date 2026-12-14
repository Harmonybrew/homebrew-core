class CondaZshCompletion < Formula
  desc "Zsh completion for conda"
  homepage "https://github.com/conda-incubator/conda-zsh-completion"
  url "https://github.com/conda-incubator/conda-zsh-completion/archive/refs/tags/v0.13.tar.gz"
  sha256 "ec0c0665a4051baa25e6ca6a4d7c2aea6bad9684914b766dc404edd32a167a66"
  license "WTFPL"
  head "https://github.com/conda-incubator/conda-zsh-completion.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b9d5f111af5a4be95d977a54fd4de42985ffea2b21abe61bde1341f826f951e9"
  end

  uses_from_macos "zsh" => :test

  def install
    zsh_completion.install "_conda"
  end

  test do
    assert_match(/^_conda \(\) \{/,
      shell_output("zsh -c 'fpath=(#{zsh_completion} $fpath); autoload _conda; which _conda'"))
  end
end
