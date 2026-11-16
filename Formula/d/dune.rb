class Dune < Formula
  desc "Composable build system for OCaml"
  homepage "https://dune.build/"
  url "https://github.com/ocaml/dune/releases/download/3.25.0/dune-3.25.0.tbz"
  sha256 "1d706779fa8405769a1ae667e4baaf4220ed87ec9d8be9d4fea0cf75bd79013b"
  license "MIT"
  compatibility_version 1
  head "https://github.com/ocaml/dune.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7777a6195ba6d1f7ce2241fe7e8675a24538b3c3e3aa0a686d2a0f87ac2d4596"
  end

  depends_on "bzip2" => :build
  depends_on "ocaml" => [:build, :test]

  if OS.ohos?
    # OpenHarmony's musl libc has no pthread cancellation or robust
    # process-shared mutex support. Avoid both in the vendored C stubs.
    patch do
      file "Patches/dune/0001-ohos-musl-missing-apis.patch"
    end
  end

  def install
    system "make", "release"
    system "make", "PREFIX=#{prefix}", "install"
    share.install prefix/"man"
    elisp.install Dir[share/"emacs/site-lisp/*"]
  end

  test do
    contents = "bar"
    target_fname = "foo.txt"
    (testpath/"dune").write("(rule (with-stdout-to #{target_fname} (echo #{contents})))")
    system bin/"dune", "build", "foo.txt", "--root", "."
    output = File.read(testpath/"_build/default/#{target_fname}")
    assert_match contents, output
  end
end
