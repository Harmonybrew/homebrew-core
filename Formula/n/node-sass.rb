class NodeSass < Formula
  desc "JavaScript implementation of a Sass compiler"
  homepage "https://github.com/sass/dart-sass"
  url "https://registry.npmjs.org/sass/-/sass-1.109.0.tgz"
  sha256 "94895b7e0bad64c9b2ec51e71a65d1ef2a482a45a895ad4675bbfadfc08a3862"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "abcc1dc2662a81ce1c1d2a8cabecb9a20eb13832049a7a2ee0d84d4ab949996d"
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    (testpath/"test.scss").write <<~SCSS
      div {
        img {
          border: 0px;
        }
      }
    SCSS

    assert_equal "div img{border:0px}",
    shell_output("#{bin}/sass --style=compressed test.scss").strip
  end
end
